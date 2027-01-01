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

tb = lib.test_bench("spi_master_tb")
for mode in range(4):
    for lsb in [False, True]:
        tb.add_config(
            name=f"mode{mode}_lsb{lsb}",
            generics=dict(spi_mode=mode, lsb_first=lsb),
        )

vu.main()