"""Check the development environment before adding simulation behaviour."""

import sys
from importlib.metadata import version

from synthetic_audiences import __version__


def test_editable_package_is_installed() -> None:
    """Distribution metadata and imported source must agree."""
    installed_version = version("llm-simulation")
    source_version = __version__
    # Set a VS Code breakpoint on the next line and inspect both variables.
    assert installed_version == source_version


def test_python_target() -> None:
    """Use the same Python minor version locally and in CI."""
    assert sys.version_info[:2] == (3, 11)
