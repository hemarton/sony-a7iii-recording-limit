"""Private, one-operation backend for the Mac app. No generic shell or restore."""
import contextlib
import fcntl
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import sys
import tempfile
import time
import traceback

import reclimit as r

REFERENCE = 'CX62201_AP2'  # tested regions: CX62201_AP2, CX62201_CEC (see Mac/Flow.swift)
SERIAL = 0x00e70003
TARGETS = {'extend': (r.ORIGINAL, r.EXTENDED), 'undo': (r.EXTENDED, r.ORIGINAL)}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def validate(blob):
    f = r.parse(blob)  # includes the native checksum
    r.check_supported(f)
    require(f.size == len(blob), 'Declared size differs from the settings file.')
    require(re.fullmatch('CX62201_[A-Z0-9]{2,12}', f.getRegion()),
            'Unknown camera region family. This app supports CX62201 only.')
    serial = f.getProperty(SERIAL).data
    require(len(serial) == 4 and serial not in (bytes(4), b'\xff'*4), 'Camera identity unavailable.')
    # Refuse ambiguous, overlapping or non-scalar limit fields.
    fields = [f._readProperty(i) for i in r.LIMIT_IDS]
    require(len({p.ptr for p in fields}) == 3 and
            all(p.size == p.maxSize == 1 and not (p.attr & 0x81) for p in fields),
            'Unexpected rec limit field layout or permissions.')
    # Header word 0x2c is a counter the camera advances on restart, so it is not part of the identity.
    key = digest(serial + blob[12:32] + blob[36:0x2c] + blob[0x30:f.header.dataOffset])
    return f.getRegion(), key


def compare(actual, expected, stage):
    # The RAM and stored copies, and repeated reads, differ in runtime values the
    # camera updates by itself (counters, timestamps, connection state). Like the
    # original script, allow up to MAX_DRIFT such bytes in the data area, but the
    # camera identity, header details, property layout and recording limit must match.
    _, key = validate(actual)
    require(len(actual) == len(expected) and actual[:4] == expected[:4] and
            actual[12:32] == expected[12:32] and key == validate(expected)[1],
            stage + ' is from a different camera or has a different settings layout.')
    require(r.limit(actual) == r.limit(expected), stage + ' has a different recording limit.')
    drift = r.diffs(actual, expected)
    print('%s: %d runtime bytes differ' % (stage, drift), flush=True)
    require(drift <= r.MAX_DRIFT,
            '%s has unexpected differences (%d bytes). Review both copies before proceeding.' % (stage, drift))
    return drift


def preview(blob, old, new):
    candidate = r.build(blob, old, new)
    count = sum(x != y for x, y in zip(blob, candidate))
    require(count in (4, 5), 'Unexpected number of changed bytes.')
    require(r.build(candidate, new, old) == blob, 'Offline Undo did not reproduce the original.')
    return candidate, count


def session(cam, mode, token, save, result):
    require(mode in ('check', 'verify', 'extend', 'undo'), 'Unknown operation.')
    memory = cam.getBackupPresetData(True)
    save('memory', memory)
    stored = cam.getBackupPresetData(False)
    save('stored', stored)
    for name, blob in [('memory', memory), ('stored', stored)]:
        f = r.parse(blob)
        result[name] = dict(region=f.getRegion(), model=f.getProperty(r.MODEL_ID).data.rstrip(b'\0').decode('ascii'),
                            version=f.header.version.rstrip(b'\0').decode('ascii'),
                            limit='%02d:%02d:%02d' % r.limit(blob))
    region, identity = validate(memory)
    compare(stored, memory, 'Stored settings')
    old = r.limit(memory)
    require(old in (r.ORIGINAL, r.EXTENDED), 'Unrecognized starting limit.')
    action = 'extend' if old == r.ORIGINAL else 'undo'
    new = TARGETS[action][1]
    out, count = preview(memory, old, new)
    preview(stored, old, new)
    result.update(identity=identity, action=action, count=count)
    # Confirm the settings did not change during the read-only work.
    fresh = cam.getBackupPresetData(True)
    if fresh != memory:
        save('changed-memory', fresh)
        try:
            compare(fresh, memory, 'Camera memory during inspection')
        except ValueError:
            raise ValueError('Camera memory changed during inspection. No change allowed.')
    if mode == 'check':
        return
    if mode == 'verify':
        require(token == identity, 'Different camera or settings layout after restart.')
        return
    require(action == mode and token == identity + '-' + str(count),
            'Camera, layout, limit or preview changed since review. Check again.')
    save('before-write', fresh)
    # Build the payload from the latest read so runtime values are not rolled back.
    out, recount = preview(fresh, old, new)
    require(recount == count, 'Camera, layout, limit or preview changed since review. Check again.')
    # The same single guarded payload and optional save as the original.
    result['attempted'] = True
    r.send_once(cam, out)
    back = cam.getBackupPresetData(True)
    save('read-back', back)
    compare(back, out, 'Memory read-back')
    disk = cam.getBackupPresetData(False)
    save('stored-read-back', disk)
    if r.limit(disk) != new:
        compare(disk, stored, 'Stored copy before save')
        cam.dev.save_approved = True
        cam.saveBackup(0)
        for _ in range(10):
            time.sleep(1)
            disk = cam.getBackupPresetData(False)
            if r.limit(disk) == new:
                break
            compare(disk, stored, 'Stored settings while saving')
        save('after-save', disk)
    compare(disk, out, 'Permanent read-back')
    compare(cam.getBackupPresetData(True), out, 'Final memory read-back')
    result['confirmed'] = '%02d:%02d:%02d' % new


def walk(nodes):
    for node in nodes:
        yield node
        yield from walk(node.get('IORegistryEntryChildren', []))


def camera_disks(nodes):
    # Use I/O Registry ancestry, never a global disk-name substring.
    # Newer macOS also copies idVendor/idProduct onto the camera's interface
    # and mass-storage child nodes, so stop descending once a camera matches.
    cameras = {}
    pending = list(nodes)
    while pending:
        node = pending.pop()
        if node.get('idVendor') != r.VENDOR or node.get('idProduct') not in r.MSC_PRODUCTS + (0x02a9, 0x0336):
            pending.extend(node.get('IORegistryEntryChildren', []))
            continue
        cameras[node['IORegistryEntryID']] = node
    require(len(cameras) == 1, 'Connect exactly one Sony camera in Mass Storage mode using a direct data cable.')
    node = next(iter(cameras.values()))
    require(node['idProduct'] in r.MSC_PRODUCTS and
            'ILCE-7M3' in (node.get('USB Product Name'), node.get('IORegistryEntryName')),
            'Expected an ILCE-7M3 in Mass Storage mode.')
    disks = {d['BSD Name'] for d in walk([node]) if d.get('Whole') is True
             and re.fullmatch(r'disk[0-9]+', d.get('BSD Name',''))}
    # The camera's drives: its built-in PMHOME drive plus any cards. Service mode
    # does not use them; they are only listed so they can be unmounted safely.
    return sorted(disks)


def devices():
    return camera_disks(plistlib.loads(subprocess.check_output(
        ['/usr/sbin/ioreg', '-a', '-r', '-c', 'IOUSBHostDevice', '-l'])))


def mounted(disks):
    table = subprocess.run(['/sbin/mount'], stdout=subprocess.PIPE, text=True).stdout
    return {d for d in disks if re.search(r'^/dev/%s(s[0-9]+)? ' % d, table, re.M)}


def release(drives=True, timeout=20, wait=time.sleep, clock=time.monotonic):
    # When a session ends the camera goes back to Mass Storage and macOS mounts its
    # drives again. Unmount them once more, so switching the camera off does not
    # leave macOS with a disk that was not ejected properly. Best effort only:
    # this runs after the session, so it cannot affect the camera's settings.
    deadline, done, quiet = clock() + timeout, set(), 0
    while clock() < deadline:
        wait(1)
        try:
            disks = set(devices())
        except Exception:
            continue  # camera still switching back, or already unplugged
        busy = mounted(disks)
        for d in sorted(busy):
            subprocess.run(['/usr/sbin/diskutil', 'unmountDisk', '/dev/' + d],
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        done |= busy
        # Without any camera drive there is nothing to wait for once the camera is back.
        quiet = quiet + 1 if (done or not drives) and not busy and disks <= done else 0
        if quiet >= 2:
            print('Camera disks unmounted again:', ' '.join(sorted(done)), flush=True)
            return True
    print('Camera disks not released within %d s' % timeout, flush=True)
    return False


def unmount(mode):
    disks = devices()
    # A card is not needed: the settings live in the camera's own memory. Normally the
    # built-in PMHOME drive is listed even without a card; if nothing is, carry on.
    if not disks:
        print('No camera drive listed; nothing to unmount', flush=True)
    for name in disks:
        path = '/dev/' + name
        info = plistlib.loads(subprocess.check_output(['/usr/sbin/diskutil', 'info', '-plist', path]))
        require(info.get('Internal') is False and info.get('WholeDisk') is True and info.get('BusProtocol') == 'USB'
                and info.get('DeviceIdentifier') == name and devices() == disks,
                'Camera disk could not be verified. No disks were unmounted for this device.')
        subprocess.run(['/usr/sbin/diskutil', 'unmountDisk', path], check=True, stdout=subprocess.PIPE)
    time.sleep(2)  # let macOS finish tearing down the disk before USB access
    return disks


def archive(folder, name, data):
    path = folder / (name + '.bin')
    with path.open('xb') as f:
        f.write(data)
        f.flush()
        os.fsync(f.fileno())
    require(path.read_bytes() == data, 'Backup verification failed.')
    with (folder / 'SHA256.txt').open('a') as manifest:
        print(digest(data), path.name, file=manifest)
        manifest.flush()
        os.fsync(manifest.fileno())


def selftest():
    # Loading a library and the Python classes does not enumerate USB devices.
    from Cryptodome.Hash import SHA256
    from libusb_package import get_library_path
    from pmca.usb.driver.generic.libusb import MscContext
    from usb.backend import libusb1
    import ctypes
    lib = get_library_path()
    require(lib and lib.is_file(), 'Missing packaged USB library.')
    ctypes.CDLL(str(lib))
    require(SHA256.new(b'test').hexdigest() == digest(b'test'), 'Crypto library unavailable.')
    require(MscContext and libusb1 and r.KNOWN_VERSION == b'37114_13.2026020901', 'Runtime check failed.')
    print('Offline runtime OK')


def main(args):
    if args == ['--self-test']:
        return selftest()
    require(len(args) == 3 and os.geteuid() == 0, 'Use the Mac app.')
    mode, token, uid = args
    require((mode == 'check' and token == '-') or
            (mode == 'verify' and re.fullmatch('[a-f0-9]{64}', token)) or
            (mode in TARGETS and re.fullmatch('[a-f0-9]{64}-[45]', token)), 'Invalid request.')
    uid = int(uid)
    require(uid >= 501 and uid == os.stat('/dev/console').st_uid, 'Use the active Mac account.')
    os.umask(0o077)
    result = dict(ok=False, attempted=False)
    drives = True
    lock = open('/private/var/run/local.a7limit.camera.lock', 'a')
    folder = Path(tempfile.mkdtemp(prefix=time.strftime('A7-Limit-%Y%m%d-%H%M%S-'), dir='/Users/Shared'))
    result['folder'] = str(folder)
    with (folder / 'Session.txt').open('x') as log, contextlib.redirect_stdout(log), contextlib.redirect_stderr(log):
        try:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                result['otherSession'] = True
                raise ValueError('Another session is active. Do not disconnect the camera.')
            print('Operation', mode, time.strftime('%H:%M:%S'), flush=True)
            print('uid %d euid %d gid %d ppid %d' % (os.getuid(), os.geteuid(), os.getgid(), os.getppid()), flush=True)
            # libusb writes its own diagnostics to file descriptor 2: keep them in this log.
            os.environ['LIBUSB_DEBUG'] = '3'
            os.dup2(log.fileno(), 2)
            drives = bool(unmount(mode))
            r.run(mode, lambda cam: session(cam, mode, token,
                  lambda name, blob: archive(folder, name, blob), result))
            result['ok'] = True
        except BaseException as exc:
            traceback.print_exc()
            result['error'] = str(exc) or 'USB communication failed. See the session log.'
        if not result.get('otherSession'):
            try:
                result['released'] = release(drives)
            except Exception:
                traceback.print_exc()
                result['released'] = False
        print(json.dumps(result))
    for file in folder.iterdir():
        os.chown(file, uid, -1)
    os.chown(folder, uid, -1)
    lock.close()
    print(json.dumps(result), flush=True)


if __name__ == '__main__':
    main(sys.argv[1:])
