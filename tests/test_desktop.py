"""No real device enumeration, authentication, settings or filesystem privileges."""
import contextlib
import io
import struct
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from types import SimpleNamespace as NS

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import desktop as app
import reclimit as r


def checked(blob):
    blob = bytearray(blob)
    struct.pack_into('<I', blob, 0x20, 0)
    struct.pack_into('<I', blob, 0x20, sum(blob))
    return bytes(blob)


def make(region='CX62201_AP2', serial=b'ABCD', limit=r.ORIGINAL, noise=0, version=r.KNOWN_VERSION):
    counts = [0]*232
    counts[60], counts[62], counts[231] = 0x376, 6, 4
    start = 256 + 6*(len(counts) + sum(counts))
    data = bytes(limit) + r.MODEL.ljust(16, b'\0') + serial + bytes([noise]) + bytes(56)
    b = bytearray(start)
    struct.pack_into('<III4sIIII', b, 0, 0, 0, 0, b'BK4\0', len(counts), sum(counts), start, len(data))
    b[40] = 1
    b[64:96] = version.ljust(32, b'\0')
    b[192:224] = region.encode().ljust(32, b'\0')
    props = {0x373: (1, 0), 0x374: (1, 1), 0x375: (1, 2), 0x376+5: (16, 3), 0x376+9: (4, 19)}
    for i, count in enumerate(counts):
        struct.pack_into('<HI', b, 256+6*i, count, sum(counts[:i]))
    for i in range(sum(counts)):
        length, offset = props.get(i, (0, 0))
        struct.pack_into('<HI', b, 256+6*(len(counts)+i), 0, (length << 24) | (start+offset) if length else 0xffffffff)
    return checked(b+data)


class Camera:
    def __init__(self, data, auto=True):
        self.mem = self.st = data
        self.auto = auto
        self.writes = self.saves = self.reads = 0
        self.dev = NS(approved=None, save_approved=False, driver=NS(backend=NS(dev=NS())))

    def getBackupPresetData(self, memory):
        self.reads += 1
        return self.mem if memory else self.st

    def setBackupPresetData(self, mode, out):
        assert mode == 2 and self.dev.approved == (2).to_bytes(4, 'little') + out
        self.writes += 1
        self.mem = out
        if self.auto:
            self.st = out

    def saveBackup(self, n):
        assert self.dev.save_approved and n == 0
        self.saves += 1
        self.st = self.mem


class Tests(unittest.TestCase):
    def setUp(self):
        self.cam = Camera(make())
        self.saved = {}
        self.data = {}
        self.check()
        self.token = self.data['identity'] + '-' + str(self.data['count'])

    def check(self, op='check', token='-'):
        self.data = {}
        with contextlib.redirect_stdout(io.StringIO()), patch.object(app.time, 'sleep'):
            app.session(self.cam, op, token, self.saved.__setitem__, self.data)

    def test_check_is_read_only(self):
        self.assertEqual((self.cam.reads, self.cam.writes, self.cam.saves), (3, 0, 0))
        self.assertEqual(set(self.saved), {'memory', 'stored'})
        self.assertEqual(self.data['memory']['region'], 'CX62201_AP2')
        self.assertEqual(self.data['action'], 'extend')
        self.assertIsNone(self.cam.dev.approved)

    def test_roundtrip(self):
        self.check('extend', self.token)
        self.assertEqual(self.data['confirmed'], '13:01:00')
        self.check('verify', self.data['identity'])
        self.assertEqual(self.data['action'], 'undo')
        self.check('undo', self.data['identity']+'-'+str(self.data['count']))
        self.assertEqual(self.cam.st, make())
        self.assertEqual((self.cam.writes, self.cam.saves), (2, 0))

    def test_fallback_once(self):
        self.cam.auto = False
        self.check('extend', self.token)
        self.assertEqual((self.cam.writes, self.cam.saves), (1, 1))

    def test_changed_device_or_details(self):
        for blob in (make(serial=b'DCBA'), make(region='CX62201_CE7'), make(limit=r.EXTENDED)):
            self.cam = Camera(blob)
            with self.assertRaises(ValueError):
                self.check('extend', self.token)
            self.assertEqual(self.cam.writes, 0)

    def test_region_warning_and_incompatible_inputs(self):
        self.cam = Camera(make(region='CX62201_CE7'))
        self.check()
        self.assertNotEqual(self.data['memory']['region'], app.REFERENCE)
        for blob in [make(region='OTHER_AP2'), make(version=b'bad'), make(limit=(0,30,0)),
                     make(serial=bytes(4)), make() + b'x', make()[:-1]+b'x']:
            self.cam = Camera(blob)
            with self.assertRaises(Exception):
                self.check()
            self.assertEqual(self.cam.writes, 0)

    def test_runtime_drift_between_copies_is_allowed(self):
        # Real cameras differ in counters between RAM and the stored copy.
        self.cam.st = make(noise=1)
        self.check()
        self.assertEqual(self.cam.writes, 0)
        self.check('extend', self.token)
        self.assertEqual(self.data['confirmed'], '13:01:00')

    def test_stored_copy_with_other_limit_or_too_much_drift(self):
        self.cam.st = make(limit=r.EXTENDED)
        with self.assertRaisesRegex(ValueError, 'different recording limit'):
            self.check('extend', self.token)
        self.cam.st = make(noise=1)
        with patch.object(r, 'MAX_DRIFT', 0), self.assertRaisesRegex(ValueError, 'unexpected differences'):
            self.check('extend', self.token)
        self.assertEqual(self.cam.writes, 0)

    def test_restart_counter_keeps_identity(self):
        blob = bytearray(make())
        blob[0x2c] += 2
        self.cam = Camera(checked(blob))
        self.check('extend', self.token)
        self.assertEqual(self.data['confirmed'], '13:01:00')

    def test_drift(self):
        with patch.object(self.cam, 'getBackupPresetData', side_effect=[make(), make(), make(limit=r.EXTENDED)]):
            with self.assertRaisesRegex(ValueError, 'changed during'):
                self.check('extend', self.token)
        self.assertEqual(self.cam.writes, 0)

    def test_payload_built_from_latest_read(self):
        reads = [make(), make(), make(noise=1)]
        get = self.cam.getBackupPresetData
        self.cam.getBackupPresetData = lambda memory: reads.pop(0) if reads else get(memory)
        self.check('extend', self.token)
        self.assertEqual(self.cam.mem, make(limit=r.EXTENDED, noise=1))

    def test_readback_corruption(self):
        for which in ['mem', 'st']:
            self.cam = Camera(make())
            send = self.cam.setBackupPresetData
            def modified(mode, out):
                send(mode, out)
                setattr(self.cam, which, make(limit=r.EXTENDED, serial=b'DCBA'))
            self.cam.setBackupPresetData = modified
            with self.assertRaisesRegex(ValueError, 'different camera'):
                self.check('extend', self.token)
            self.assertTrue(self.data['attempted'])
            self.assertEqual((self.cam.writes, self.cam.saves), (1, 0))

    def test_block_if_backup_fails(self):
        def fail(name, blob):
            if name == 'before-write':
                raise OSError('disk full')
        with self.assertRaises(OSError), contextlib.redirect_stdout(io.StringIO()):
            app.session(self.cam, 'extend', self.token, fail, {})
        self.assertEqual(self.cam.writes, 0)

    def test_archive(self):
        with tempfile.TemporaryDirectory() as d:
            app.archive(Path(d), 'test', make())
            self.assertEqual((Path(d)/'test.bin').read_bytes(), make())
            self.assertIn(app.digest(make()), (Path(d)/'SHA256.txt').read_text())
            with self.assertRaises(FileExistsError):
                app.archive(Path(d), 'test', make())

    def test_usb_ancestry(self):
        disk = {'Whole':True,'BSD Name':'disk6'}
        body = {'idVendor':r.VENDOR, 'idProduct':r.MSC_PRODUCT, 'IORegistryEntryID':3,
                'USB Product Name':'ILCE-7M3', 'IORegistryEntryChildren':[disk]}
        self.assertEqual(app.camera_disks([body, {'Whole':True,'BSD Name':'disk9'}]), ['disk6'])
        # macOS 26 repeats the IDs on child interface nodes; still one camera.
        iface = {'idVendor':r.VENDOR, 'idProduct':0x0c02, 'IORegistryEntryID':4, 'IORegistryEntryChildren':[disk]}
        newer = dict(body, idProduct=0x0c02, IORegistryEntryChildren=[iface])
        self.assertEqual(app.camera_disks([newer]), ['disk6'])
        self.assertEqual(app.camera_disks([dict(body, IORegistryEntryChildren=[])]), [])  # no card
        for nodes in [[], [body,dict(body, IORegistryEntryID=5)], [dict(body,idProduct=0x0336)]]:
            with self.assertRaises(ValueError):
                app.camera_disks(nodes)

    def test_no_camera_drive_is_not_an_error(self):
        with patch.object(app, 'devices', lambda: []), patch.object(app.time, 'sleep', lambda s: None):
            for mode in ('check', 'extend', 'undo', 'verify'):
                self.assertEqual(app.unmount(mode), [])

    def test_release_without_card(self):
        now = [0]
        with patch.object(app, 'devices', lambda: []), patch.object(app, 'mounted', lambda d: set()):
            self.assertTrue(app.release(drives=False, wait=lambda s: now.__setitem__(0, now[0] + s), clock=lambda: now[0]))
        self.assertLess(now[0], 5)

    def test_release_unmounts_remounted_cards(self):
        calls, now = [], [0]
        seen = iter([ValueError('switching'), ['disk6'], ['disk6'], ['disk6'], ['disk6']])
        def devices():
            item = next(seen)
            if isinstance(item, Exception): raise item
            return item
        mounted = iter([{'disk6'}, set(), set(), set()])
        def wait(s): now[0] += s
        with patch.object(app, 'devices', devices), \
             patch.object(app, 'mounted', lambda d: next(mounted)), \
             patch.object(app.subprocess, 'run', lambda cmd, **k: calls.append(cmd)):
            self.assertTrue(app.release(wait=wait, clock=lambda: now[0]))
        self.assertEqual(calls, [['/usr/sbin/diskutil', 'unmountDisk', '/dev/disk6']])

    def test_release_gives_up_when_camera_is_gone(self):
        now = [0]
        def gone(): raise ValueError('no camera')
        with patch.object(app, 'devices', gone):
            self.assertFalse(app.release(timeout=5, wait=lambda s: now.__setitem__(0, now[0] + s), clock=lambda: now[0]))


if __name__ == '__main__':
    unittest.main()
