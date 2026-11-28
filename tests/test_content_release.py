#!/usr/bin/env python3
import importlib.util, json, struct, tempfile, unittest, zipfile
from pathlib import Path
from unittest.mock import patch
spec=importlib.util.spec_from_file_location('content_release',Path(__file__).resolve().parents[1]/'tools/build/content_release.py'); c=importlib.util.module_from_spec(spec); spec.loader.exec_module(c)
class ContentBuildTests(unittest.TestCase):
    def fixture(self,root,version='2.9.3',asset=b'unchanged'):
        apk=root/(version+'.apk')
        with zipfile.ZipFile(apk,'w') as z:
            for p,b in {'data/version.json':json.dumps({'version_name':version,'version_code':int(version.split('.')[-1])+20900}),'data/content_platform.json':json.dumps({'platform_id':'a'*64}),'.godot/imported/art.ctex':asset,'scripts/main.gdc':b'logic','main.tscn.remap':'[remap]\npath="res://.godot/exported/main.scn"','.godot/exported/main.scn':b'scene','content_bootstrap.tscn.remap':'[remap]\npath="res://.godot/exported/bootstrap.scn"','.godot/exported/bootstrap.scn':b'protected','scripts/content_store.gdc':b'protected'}.items(): z.writestr('assets/'+p,b)
        return apk
    def test_deterministic_and_protected(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d); apk=self.fixture(root)
            a=c.build(apk,root/'a'); b=c.build(apk,root/'b'); self.assertEqual(a,b)
            logic=(root/'a'/('obj-'+a['logic']['sha256']+'.zip'))
            with zipfile.ZipFile(logic) as z:
                self.assertNotIn('scripts/content_store.gdc',z.namelist()); self.assertNotIn('.godot/exported/bootstrap.scn',z.namelist()); self.assertIn('.godot/exported/main.scn',z.namelist())
    def test_multi_version_jump(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d); a=c.build(self.fixture(root),root/'a')
            b=c.build(self.fixture(root,'2.9.7'),root/'b',a)
            self.assertEqual(a['assets'],b['assets']); self.assertNotEqual(a['logic']['sha256'],b['logic']['sha256'])
            self.assertEqual(len(list((root/'b').glob('obj-*.zip'))),1)
            newer=c.build(self.fixture(root,'2.9.8',b'changed'),root/'c',b)
            self.assertNotEqual(b['assets'][0]['sha256'],newer['assets'][0]['sha256'])
    def test_path_rejection(self):
        with self.assertRaises(ValueError): c.pack({'../bad':b'x'})
    def test_previous_host_not_trusted(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d); apk=self.fixture(root); a=c.build(apk,root/'a'); a['assets'][0]['url']='https://example.com/obj-'+a['assets'][0]['sha256']+'.zip'
            b=c.build(apk,root/'b',a); self.assertTrue(b['assets'][0]['url'].startswith('https://github.com/'))
    def test_delta_is_deterministic_only_missing_stored_objects(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d); old=c.build(self.fixture(root),root/'old')
            current=c.build(self.fixture(root,'2.9.4',b'changed'),root/'objects',old)
            archive=c.build_delta(root/'objects',root/'release',current,old)
            second=c.build_delta(root/'objects',root/'repeat',current,old)
            self.assertEqual(archive.name,'delta-from-20903.zip')
            self.assertEqual((archive.parent/'stable-content-delta.txt').read_text(),archive.name+'\n')
            self.assertEqual(archive.read_bytes(),second.read_bytes())
            names=['obj-'+obj['sha256']+'.zip' for obj in [current['logic']]+current['assets']]
            data=archive.read_bytes()
            with zipfile.ZipFile(archive) as z:
                self.assertEqual(z.namelist(),sorted(names))
                for member in z.infolist():
                    self.assertEqual(member.compress_type,zipfile.ZIP_STORED)
                    self.assertEqual(member.flag_bits,0)
                    self.assertEqual(member.extra,b'')
                    self.assertEqual(member.file_size,member.compress_size)
                    self.assertEqual(z.read(member),(root/'objects'/member.filename).read_bytes())
                    local=struct.unpack_from('<I5H3I2H',data,member.header_offset)
                    self.assertEqual((local[0],local[2],local[3],local[7],local[8],local[10]),(0x04034b50,0,0,member.file_size,member.file_size,0))
    def test_delta_omits_reused_assets_and_keeps_individual_upload_inventory(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d); old=c.build(self.fixture(root),root/'old')
            current=c.build(self.fixture(root,'2.9.4'),root/'objects',old)
            archive=c.build_delta(root/'objects',root/'release',current,old)
            with zipfile.ZipFile(archive) as z:
                self.assertEqual(z.namelist(),['obj-'+current['logic']['sha256']+'.zip'])
                self.assertEqual(z.namelist(),(root/'objects'/'content-upload-list.txt').read_text().splitlines())
            for budget in ('MAX_DELTA_BYTES','MAX_DELTA_ENTRY_BYTES'):
                with self.subTest(budget=budget),patch.object(c,budget,1):
                    self.assertIsNone(c.build_delta(root/'objects',root/'release',current,old))
                    self.assertEqual((archive.parent/'stable-content-delta.txt').read_text(),'')
            self.assertIsNone(c.build_delta(root/'objects',root/'release',current,None))
    def test_no_delta_if_installed_client_rejects_platform(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d); old=c.build(self.fixture(root),root/'old')
            current=c.build(self.fixture(root,'2.9.4'),root/'objects',old)
            current['platform_id']='b'*64
            self.assertIsNone(c.build_delta(root/'objects',root/'release',current,old))
            self.assertEqual((root/'release'/'stable-content-delta.txt').read_text(),'')
    def test_delta_rejects_same_version_and_digest_mismatch(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d); old=c.build(self.fixture(root),root/'old')
            current=c.build(self.fixture(root,'2.9.4'),root/'objects',old)
            with self.assertRaisesRegex(ValueError,'older Android version'):
                c.build_delta(root/'objects',root/'release',old,old)
            path=root/'objects'/('obj-'+current['logic']['sha256']+'.zip')
            path.write_bytes(b'?'*path.stat().st_size)
            with self.assertRaisesRegex(ValueError,'digest mismatch'):
                c.build_delta(root/'objects',root/'release',current,old)
            self.assertEqual((root/'release'/'stable-content-delta.txt').read_text(),'')
            self.assertEqual(list((root/'release').glob('*.zip*')),[])
if __name__=='__main__': unittest.main()
