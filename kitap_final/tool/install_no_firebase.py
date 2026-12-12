from pathlib import Path
import re
root=Path.cwd()
if not (root/'pubspec.yaml').exists() or not (root/'lib/main.dart').exists(): raise SystemExit('Run in kitap_final')
for p in (root/'android').rglob('*'):
    if p.is_file() and p.name in ('build.gradle','build.gradle.kts','settings.gradle','settings.gradle.kts'):
        s=p.read_text(); s=''.join(line for line in s.splitlines(keepends=True) if 'com.google.gms.google-services' not in line and 'com.google.firebase.crashlytics' not in line and 'com.google.firebase:firebase' not in line and 'com.google.gms:google-services' not in line); p.write_text(s)
for rel in ('lib/firebase_options.dart','firebase.json','android/app/google-services.json','ios/Runner/GoogleService-Info.plist','macos/Runner/GoogleService-Info.plist'):
    p=root/rel
    if p.exists(): p.unlink()
# Allow only the local loopback mock API via cleartext. Internet API still uses HTTPS.
manifest=root/'android/app/src/main/AndroidManifest.xml';s=manifest.read_text()
if 'android:networkSecurityConfig' not in s:
    s=s.replace('<application', '<application\n        android:networkSecurityConfig="@xml/kitap_network_security"',1)
if 'android.permission.INTERNET' not in s: s=s.replace('<application','<uses-permission android:name="android.permission.INTERNET" />\n    <application',1)
manifest.write_text(s)
p=root/'android/app/src/main/res/xml/kitap_network_security.xml';p.parent.mkdir(parents=True,exist_ok=True);p.write_text('<?xml version="1.0" encoding="utf-8"?>\n<network-security-config><base-config cleartextTrafficPermitted="false"/><domain-config cleartextTrafficPermitted="true"><domain>127.0.0.1</domain><domain>localhost</domain><domain>10.0.2.2</domain></domain-config></network-security-config>\n')
p=root/'.gitignore';s=p.read_text() if p.exists() else '';p.write_text(s+'\n/tool/.kitap_mock_data.json\n/tool/.kitap_mock_data.tmp\n')
# Other Dart files may still have direct USE_FAKES declarations, consolidate simple patterns.
for p in (root/'lib').rglob('*.dart'):
    if p.name=='env.dart': continue
    s=p.read_text(); pattern=r"(?:const\s+)?bool\.fromEnvironment\(['\"]USE_FAKES['\"]\)"
    if re.search(pattern,s):
        import os
        relative=os.path.relpath(root/'lib/core/env.dart',p.parent).replace(os.sep,'/')
        s=re.sub(pattern,'Env.useFakes',s)
        if not re.search(r"import ['\"][^'\"]*env\.dart['\"]",s): s=f"import '{relative}';\n"+s
        p.write_text(s)
print('Android Firebase configuration removed. Run flutter pub remove next.')
