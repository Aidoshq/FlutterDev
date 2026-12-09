from pathlib import Path
import subprocess
import shutil

root = Path(__file__).resolve().parent
(root / "warmups").mkdir(exist_ok=True)
for name in ('counter', 'fake_list', 'form'):
    target = root / 'warmups' / name
    if target.exists():
        print(f'Skipping existing {target}: no files overwritten.')
        continue
    subprocess.run(['flutter', 'create', '--project-name', 'warmup_' + name, str(target)], check=True)
    if name != 'form':
        subprocess.run(['flutter', 'pub', 'add', 'provider'], cwd=target, check=True)
    demo_test = target / 'test' / 'widget_test.dart'
    if demo_test.exists():
        demo_test.unlink()
    shutil.copytree(root / 'reference' / name, target, dirs_exist_ok=True)
    subprocess.run(['dart', 'format', 'lib', 'test'], cwd=target, check=True)
    print(f'Created {target}')
