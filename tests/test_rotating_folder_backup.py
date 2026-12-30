#!/usr/bin/env python3
"""Tests of rotating_folder_backup. Run: tests/test_rotating_folder_backup.py"""
import importlib.machinery
import importlib.util
import pathlib
import sys
import time
import unittest
from unittest import mock

sys.dont_write_bytecode = True
TOOL = str(pathlib.Path(__file__).resolve().parent.parent / 'rotating_folder_backup')
loader = importlib.machinery.SourceFileLoader('rotating_folder_backup', TOOL)
tool = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
loader.exec_module(tool)


class BackupName(unittest.TestCase):
    def test_the_name_has_the_time_of_the_backup_with_its_seconds(self):
        now = time.strptime('2026-01-02 03:04:44', '%Y-%m-%d %H:%M:%S')
        with mock.patch.object(tool.time, 'gmtime', return_value=now), \
                mock.patch.object(tool.os, 'system') as system, mock.patch('builtins.print'):
            tool.backupTGZ('mysql', '/var/lib/mysql/', '/mnt/backups/')
        self.assertIn('/mnt/backups/mysql.2026-01-02-at-03-04-44.tar.gz', system.call_args[0][0])


if __name__ == '__main__':
    unittest.main()
