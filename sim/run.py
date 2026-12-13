from pathlib import Path
from vunit import VUnit

root = Path(__file__).parent.parent

vu = VUnit.from_argv(compile_builtins=False)
vu.add_vhdl_builtins()

lib = vu.add_library("lib")
for f in (root / "rtl").rglob("*.vhd"):
    lib.add_source_file(f)
for f in (root / "pkg").rglob("*.vhd"):
    lib.add_source_file(f)
for f in (root / "sim").rglob("*_tb.vhd"):
    lib.add_source_file(f)

vu.main()