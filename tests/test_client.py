import contextlib
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from client import WATCHER_CONFIG


class ClientTests(unittest.TestCase):
    def test_macvlan_initializes_topolograph_environment(self) -> None:
        with tempfile.TemporaryDirectory() as directory, contextlib.chdir(directory):
            Path('.env.template').write_text('TOPOLOGRAPH_HOST=localhost\nWEBHOOK_URL=localhost\n')
            watcher = WATCHER_CONFIG(1)
            replies = ['ens192.100', '10.20.30.2/24', '49.0001', '', '192.0.2.10', '', 'org', 'watcher', '']
            with patch('builtins.input', side_effect=replies), patch.object(watcher, 'do_check_topolograph_availability'), patch.object(watcher, '_existing_topolograph_api_token_from_template_env', return_value=''):
                watcher.add_watcher_dialog_macvlan()
            self.assertTrue(Path('.env').is_file())
            self.assertEqual(Path('.env').read_text(), 'TOPOLOGRAPH_HOST=192.0.2.10\nWEBHOOK_URL=192.0.2.10\n')


if __name__ == '__main__':
    unittest.main()
