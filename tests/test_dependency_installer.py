from pathlib import Path
import re
root = Path(__file__).resolve().parents[1]
main = (root / 'AMEDYST_main.m').read_text()
install = (root / 'setup_StimTemplate.m').read_text()
gui = (root / 'src' / 'AMEDYST_GUI.m').read_text()
readme = (root / 'README.md').read_text()
compact_main = re.sub(r'\s+', '', main)
compact_install = re.sub(r'\s+', '', install)
for symbol in ['EventPlanning','EventRecorder','SampleRecorder','KbLogger']:
    assert symbol in main and symbol in install
assert 'https://github.com/benoitberanger/StimTemplate/' in install
assert 'websave(zipFile,repoURL)' in compact_install
assert 'addpath(installedPath)' in install
assert 'setup_StimTemplate' in main
assert 'vendor' in (root/'setup_AMEDYST.m').read_text()
assert compact_main.index('MEG:MissingStimTemplate') < compact_main.index('S.PTB=StartPTB();')
assert 'C:\\Users\\karim.ndiaye\\' not in gui
assert 'Apache License' in (root/'LICENSE.md').read_text()
assert (root/'vendor'/'INSTALLATION.txt').exists()
print('PASS: setup, load path, preflight and offline instructions')
