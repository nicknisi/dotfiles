#!/usr/bin/env python3
"""Check Pi's local dependencies without borrowing any checkouts from the host."""

import os
from pathlib import Path
import subprocess
import tempfile
import tomllib

ROOT = Path(__file__).resolve().parents[2]
bootstrap = tomllib.loads((ROOT / 'config/mise/config.toml').read_text())['bootstrap']

with tempfile.TemporaryDirectory() as tmp:
    home = Path(tmp).resolve()
    env = dict(HOME=str(home), PATH=os.environ['PATH'], GIT_CONFIG_NOSYSTEM='1',
               GIT_ALLOW_PROTOCOL='file', GIT_TERMINAL_PROMPT='0')

    def run(*args):
        subprocess.run(args, cwd=home, env=env, check=True)

    # Only the declared clones exist. Riker needs a real origin/main for post-tools.
    for dest in bootstrap['repos']:
        if not dest.startswith('~/Developer/') or '..' in Path(dest).parts:
            raise ValueError(f'Unexpected checkout path: {dest}')
        repo = home / dest[2:]
        if repo.name != 'riker':
            repo.mkdir(parents=True)
            continue
        run('git', 'init', '-qb', 'main', 'origin')
        package = home / 'origin/packages/riker/bin'
        package.mkdir(parents=True)
        (package / 'riker.ts').write_text('#!/bin/sh\necho fixture\n')
        (package / 'riker.ts').chmod(0o755)
        run('git', '-C', 'origin', 'add', 'packages')
        run('git', '-C', 'origin', '-c', 'user.name=Fixture', '-c', 'user.email=test@example.invalid',
            'commit', '-qm', 'fixture')
        run('git', 'clone', '-q', 'origin', repo)

    # Stub only the network install. Reapplying must leave the live checkout alone.
    hook = bootstrap['hooks'].get('post-tools', {}).get('run', '')
    for _ in range(2):
        run('sh', '-ec', '''pnpm() {
            test "$*" = 'install --filter riker' && echo install >> "$HOME/log"
        }
        ''' + hook)
    run(ROOT / 'bin/pi-doctor')
    assert (home / 'log').read_text() == 'install\n'
    assert (home / '.local/bin/riker').samefile(home / 'Developer/riker-live/packages/riker/bin/riker.ts')
    run(home / '.local/bin/riker')
    assert not subprocess.check_output(['git', '-C', 'Developer/riker-live', 'branch', '--show-current'],
                                       cwd=home, env=env)
