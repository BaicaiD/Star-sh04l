# Linux 侧脚本总索引

共 **127** 个 bash 脚本，全部在构建机 `ricewine@192.168.159.128` 上执行，
统一入口是 `windows-host/remote.ps1`（本地脚本 base64 后管道喂给远端 `bash -s`，规避 Windows 侧引号丢失）。

| # | 脚本 | 阶段 | 大小 |
|---:|---|---|---:|
| 10 | `10_inspect.sh` | P1 源码侦察与首次构建 | 0.8 KB |
| 100 | `100_check24.sh` | P9 内核栈几何测量 | 0.7 KB |
| 101 | `101_wrapper.sh` | P9 内核栈几何测量 | 0.6 KB |
| 102 | `102_select.sh` | P9 内核栈几何测量 | 1 KB |
| 103 | `103_poll.sh` | P9 内核栈几何测量 | 0.4 KB |
| 104 | `104_rwv.sh` | P9 内核栈几何测量 | 1 KB |
| 105 | `105_futexops.sh` | P9 内核栈几何测量 | 1.1 KB |
| 106 | `106_lockpi.sh` | P9 内核栈几何测量 | 1.1 KB |
| 107 | `107_bigcopy.sh` | P9 内核栈几何测量 | 1.1 KB |
| 108 | `108_scan.sh` | P9 内核栈几何测量 | 1.7 KB |
| 109 | `109_scan2.sh` | P9 内核栈几何测量 | 1.5 KB |
| 11 | `11_structure.sh` | P1 源码侦察与首次构建 | 0.6 KB |
| 110 | `110_pwritev.sh` | P9 内核栈几何测量 | 1.4 KB |
| 111 | `111_compat.sh` | P9 内核栈几何测量 | 1 KB |
| 112 | `112_sendto.sh` | P9 内核栈几何测量 | 1.3 KB |
| 113 | `113_syssendmsg.sh` | P9 内核栈几何测量 | 0.4 KB |
| 114 | `114_tail.sh` | P9 内核栈几何测量 | 0.3 KB |
| 115 | `115_src.sh` | P9 内核栈几何测量 | 0.3 KB |
| 116 | `116_whatis.sh` | P9 内核栈几何测量 | 0.6 KB |
| 117 | `117_einval.sh` | P9 内核栈几何测量 | 0.4 KB |
| 118 | `118_entry.sh` | P9 内核栈几何测量 | 0.5 KB |
| 119 | `119_spinfunc.sh` | P9 内核栈几何测量 | 0.4 KB |
| 12 | `12_extract.sh` | P1 源码侦察与首次构建 | 0.9 KB |
| 120 | `120_cc.sh` | P9 内核栈几何测量 | 0.8 KB |
| 121 | `121_offsets.sh` | P10 偏移填充与 QEMU lab | 0.2 KB |
| 122 | `122_qemulab.sh` | P10 偏移填充与 QEMU lab | 0.2 KB |
| 123 | `123_findlab.sh` | P10 偏移填充与 QEMU lab | 0.4 KB |
| 124 | `124_lab.sh` | P10 偏移填充与 QEMU lab | 0.3 KB |
| 125 | `125_syms.sh` | P10 偏移填充与 QEMU lab | 0.5 KB |
| 126 | `126_buildmin.sh` | P10 偏移填充与 QEMU lab | 0.2 KB |
| 127 | `127_buildmin.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.9 KB |
| 128 | `128_pack.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.8 KB |
| 129 | `129_startqemu.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.6 KB |
| 13 | `13_defconfig.sh` | P1 源码侦察与首次构建 | 0.6 KB |
| 130 | `130_rom.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.3 KB |
| 131 | `131_qemu2.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.7 KB |
| 132 | `132_gdb.sh` | P11 最小 QEMU 内核与多架构 gdb | 1.4 KB |
| 133 | `133_gdbfind.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.3 KB |
| 134 | `134_gdbinst.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.3 KB |
| 135 | `135_gdbx.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.4 KB |
| 136 | `136_gdbx2.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.5 KB |
| 137 | `137_gdbarch.sh` | P11 最小 QEMU 内核与多架构 gdb | 1.3 KB |
| 138 | `138_boot.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.6 KB |
| 139 | `139_pack2.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.4 KB |
| 14 | `14_defconfig.sh` | P1 源码侦察与首次构建 | 0.7 KB |
| 140 | `140_init.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.4 KB |
| 141 | `141_live.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.7 KB |
| 142 | `142_t2.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.6 KB |
| 143 | `143_t3.sh` | P11 最小 QEMU 内核与多架构 gdb | 0.7 KB |
| 144 | `144_devpi.sh` | P12 设备侧偏移与 ashmem 校验 | 0.4 KB |
| 145 | `145_verify_off.sh` | P12 设备侧偏移与 ashmem 校验 | 0.8 KB |
| 146 | `146_dump.sh` | P12 设备侧偏移与 ashmem 校验 | 0.1 KB |
| 147 | `147_verify_ashmem.sh` | P12 设备侧偏移与 ashmem 校验 | 0.9 KB |
| 148 | `148_allashmem.sh` | P12 设备侧偏移与 ashmem 校验 | 1 KB |
| 149 | `149_state.sh` | P12 设备侧偏移与 ashmem 校验 | 0.5 KB |
| 15 | `15_build.sh` | P1 源码侦察与首次构建 | 0.5 KB |
| 150 | `150_probe.sh` | P13 pselect 帧几何反汇编 | 0.8 KB |
| 150 | `150_selectframe.sh` | P13 pselect 帧几何反汇编 | 1 KB |
| 151 | `151_pselectframe.sh` | P13 pselect 帧几何反汇编 | 0.9 KB |
| 16 | `16_poll.sh` | P1 源码侦察与首次构建 | 0.5 KB |
| 17 | `17_certfail.sh` | P2 模块签名证书 | 0.3 KB |
| 18 | `18_certs.sh` | P2 模块签名证书 | 0.6 KB |
| 19 | `19_fixcerts.sh` | P2 模块签名证书 | 0.6 KB |
| 20 | `20_build2.sh` | P3 编译与链接错误修复 | 0.6 KB |
| 21 | `21_diag.sh` | P3 编译与链接错误修复 | 0.7 KB |
| 22 | `22_diag2.sh` | P3 编译与链接错误修复 | 0.7 KB |
| 23 | `23_diag3.sh` | P3 编译与链接错误修复 | 0.6 KB |
| 24 | `24_header.sh` | P3 编译与链接错误修复 | 0.6 KB |
| 25 | `25_grep.sh` | P3 编译与链接错误修复 | 0.7 KB |
| 26 | `26_build3.sh` | P3 编译与链接错误修复 | 1.6 KB |
| 27 | `27_linkerr.sh` | P3 编译与链接错误修复 | 0.6 KB |
| 28 | `28_ldcmd.sh` | P3 编译与链接错误修复 | 0.9 KB |
| 29 | `29_more.sh` | P3 编译与链接错误修复 | 0.9 KB |
| 30 | `30_modv.sh` | P3 编译与链接错误修复 | 0.6 KB |
| 31 | `31_modv2.sh` | P3 编译与链接错误修复 | 0.7 KB |
| 32 | `32_rebuild.sh` | P3 编译与链接错误修复 | 0.6 KB |
| 33 | `33_fixlds.sh` | P3 编译与链接错误修复 | 1.4 KB |
| 34 | `34_image.sh` | P4 Image / DTB / DTBO 打包 | 0.8 KB |
| 35 | `35_copy.sh` | P4 Image / DTB / DTBO 打包 | 0.9 KB |
| 36 | `36_dwarf.sh` | P4 Image / DTB / DTBO 打包 | 0.9 KB |
| 37 | `37_dtbs.sh` | P4 Image / DTB / DTBO 打包 | 0.6 KB |
| 38 | `38_karsdtb.sh` | P4 Image / DTB / DTBO 打包 | 0.4 KB |
| 39 | `39_dtsmake.sh` | P4 Image / DTB / DTBO 打包 | 0.5 KB |
| 40 | `40_dtbo.sh` | P4 Image / DTB / DTBO 打包 | 0.6 KB |
| 41 | `41_karsonly.sh` | P4 Image / DTB / DTBO 打包 | 0.5 KB |
| 42 | `42_dtbomanual.sh` | P4 Image / DTB / DTBO 打包 | 0.8 KB |
| 43 | `43_mkdtbo.sh` | P4 Image / DTB / DTBO 打包 | 0.1 KB |
| 50 | `50_diffupstream.sh` | P5 与上游 4.14.190 逐函数比对 | 1 KB |
| 51 | `51_diffsched.sh` | P5 与上游 4.14.190 逐函数比对 | 0.8 KB |
| 52 | `52_fncompare.sh` | P5 与上游 4.14.190 逐函数比对 | 1.3 KB |
| 53 | `53_fncompare2.sh` | P5 与上游 4.14.190 逐函数比对 | 1 KB |
| 60 | `60_qemusetup.sh` | P6 QEMU 实验环境搭建 | 1.9 KB |
| 61 | `61_callsites.sh` | P6 QEMU 实验环境搭建 | 0.7 KB |
| 62 | `62_chain.sh` | P6 QEMU 实验环境搭建 | 0.4 KB |
| 63 | `63_pollbuild.sh` | P6 QEMU 实验环境搭建 | 0.5 KB |
| 64 | `64_wait.sh` | P6 QEMU 实验环境搭建 | 0.4 KB |
| 65 | `65_exp1.sh` | P6 QEMU 实验环境搭建 | 0.2 KB |
| 66 | `66_fixqemu.sh` | P6 QEMU 实验环境搭建 | 0.5 KB |
| 67 | `67_getdeps.sh` | P6 QEMU 实验环境搭建 | 0.7 KB |
| 68 | `68_moredeps.sh` | P6 QEMU 实验环境搭建 | 1.2 KB |
| 69 | `69_retryaddr.sh` | P6 QEMU 实验环境搭建 | 0.3 KB |
| 70 | `70_trylock.sh` | P7 QEMU 上的链行为实验 | 0.2 KB |
| 71 | `71_exp2.sh` | P7 QEMU 上的链行为实验 | 0.3 KB |
| 72 | `72_locked.sh` | P7 QEMU 上的链行为实验 | 0.1 KB |
| 73 | `73_trigger.sh` | P7 QEMU 上的链行为实验 | 0.2 KB |
| 74 | `74_exp3.sh` | P7 QEMU 上的链行为实验 | 0.1 KB |
| 75 | `75_labels.sh` | P7 QEMU 上的链行为实验 | 0.4 KB |
| 76 | `76_exp4.sh` | P7 QEMU 上的链行为实验 | 0.3 KB |
| 77 | `77_raw.sh` | P7 QEMU 上的链行为实验 | 0.8 KB |
| 78 | `78_ptype.sh` | P7 QEMU 上的链行为实验 | 0.6 KB |
| 79 | `79_l3.sh` | P7 QEMU 上的链行为实验 | 0.9 KB |
| 80 | `80_disasm.sh` | P7 QEMU 上的链行为实验 | 0.3 KB |
| 81 | `81_checks.sh` | P7 QEMU 上的链行为实验 | 0.8 KB |
| 82 | `82_cross.sh` | P7 QEMU 上的链行为实验 | 0.9 KB |
| 83 | `83_list.sh` | P7 QEMU 上的链行为实验 | 0.8 KB |
| 84 | `84_cprobe.sh` | P7 QEMU 上的链行为实验 | 0.9 KB |
| 85 | `85_l3cross.sh` | P7 QEMU 上的链行为实验 | 0.8 KB |
| 90 | `90_findboot.sh` | P8 从设备 boot 分区恢复符号表 | 0.4 KB |
| 91 | `91_bootinfo.sh` | P8 从设备 boot 分区恢复符号表 | 1 KB |
| 92 | `92_extract.sh` | P8 从设备 boot 分区恢复符号表 | 1.1 KB |
| 93 | `93_v2e.sh` | P8 从设备 boot 分区恢复符号表 | 0.5 KB |
| 94 | `94_v2e2.sh` | P8 从设备 boot 分区恢复符号表 | 0.4 KB |
| 95 | `95_v2e3.sh` | P8 从设备 boot 分区恢复符号表 | 0.3 KB |
| 96 | `96_lookup.sh` | P8 从设备 boot 分区恢复符号表 | 1.4 KB |
| 97 | `97_disasm.sh` | P8 从设备 boot 分区恢复符号表 | 0.4 KB |
| 98 | `98_sendmsg.sh` | P8 从设备 boot 分区恢复符号表 | 0.8 KB |
| 99 | `99_smdetail.sh` | P8 从设备 boot 分区恢复符号表 | 0.6 KB |

## 阶段汇总

- **P1 源码侦察与首次构建**（7 个）
  `10_inspect`、`11_structure`、`12_extract`、`13_defconfig`、`14_defconfig`、`15_build`、`16_poll`
- **P2 模块签名证书**（3 个）
  `17_certfail`、`18_certs`、`19_fixcerts`
- **P3 编译与链接错误修复**（14 个）
  `20_build2`、`21_diag`、`22_diag2`、`23_diag3`、`24_header`、`25_grep`、`26_build3`、`27_linkerr`、`28_ldcmd`、`29_more`、`30_modv`、`31_modv2`、`32_rebuild`、`33_fixlds`
- **P4 Image / DTB / DTBO 打包**（10 个）
  `34_image`、`35_copy`、`36_dwarf`、`37_dtbs`、`38_karsdtb`、`39_dtsmake`、`40_dtbo`、`41_karsonly`、`42_dtbomanual`、`43_mkdtbo`
- **P5 与上游 4.14.190 逐函数比对**（4 个）
  `50_diffupstream`、`51_diffsched`、`52_fncompare`、`53_fncompare2`
- **P6 QEMU 实验环境搭建**（10 个）
  `60_qemusetup`、`61_callsites`、`62_chain`、`63_pollbuild`、`64_wait`、`65_exp1`、`66_fixqemu`、`67_getdeps`、`68_moredeps`、`69_retryaddr`
- **P7 QEMU 上的链行为实验**（16 个）
  `70_trylock`、`71_exp2`、`72_locked`、`73_trigger`、`74_exp3`、`75_labels`、`76_exp4`、`77_raw`、`78_ptype`、`79_l3`、`80_disasm`、`81_checks`、`82_cross`、`83_list`、`84_cprobe`、`85_l3cross`
- **P8 从设备 boot 分区恢复符号表**（10 个）
  `90_findboot`、`91_bootinfo`、`92_extract`、`93_v2e`、`94_v2e2`、`95_v2e3`、`96_lookup`、`97_disasm`、`98_sendmsg`、`99_smdetail`
- **P9 内核栈几何测量**（21 个）
  `100_check24`、`101_wrapper`、`102_select`、`103_poll`、`104_rwv`、`105_futexops`、`106_lockpi`、`107_bigcopy`、`108_scan`、`109_scan2`、`110_pwritev`、`111_compat`、`112_sendto`、`113_syssendmsg`、`114_tail`、`115_src`、`116_whatis`、`117_einval`、`118_entry`、`119_spinfunc`、`120_cc`
- **P10 偏移填充与 QEMU lab**（6 个）
  `121_offsets`、`122_qemulab`、`123_findlab`、`124_lab`、`125_syms`、`126_buildmin`
- **P11 最小 QEMU 内核与多架构 gdb**（17 个）
  `127_buildmin`、`128_pack`、`129_startqemu`、`130_rom`、`131_qemu2`、`132_gdb`、`133_gdbfind`、`134_gdbinst`、`135_gdbx`、`136_gdbx2`、`137_gdbarch`、`138_boot`、`139_pack2`、`140_init`、`141_live`、`142_t2`、`143_t3`
- **P12 设备侧偏移与 ashmem 校验**（6 个）
  `144_devpi`、`145_verify_off`、`146_dump`、`147_verify_ashmem`、`148_allashmem`、`149_state`
- **P13 pselect 帧几何反汇编**（3 个）
  `150_probe`、`150_selectframe`、`151_pselectframe`
