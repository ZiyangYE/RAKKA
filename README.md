# RAKKA (Vibed RISC Core for FPGA Design)

[English](#english) | [中文](#中文)

## English

RAKKA is a vibed 32-bit RISC core for FPGA design.

Project story:
- Developed with 4 Claude Max 20x subscriptions + 1 Gemini Pro subscription.
- Completed in one month.

Implementation platform:
- Artix-7 A7-35T

Implementation results:

Timing:
- Setup worst slack (WNS): 0.125 ns
- Hold worst slack (WHS): 0.058 ns
- Max Freq (estimated): 101.27 MHz

Utilization:
- Slice LUTs: 3194
- Slice Registers: 2224
- Block RAM Tile: 4
- DSPs: 3

Testing and bug reports:
- In addition to this project, I also performed as much testing as possible.
- However, I cannot guarantee that there are no bugs.
- If you find a bug, please provide the HEX file and the reproduction steps.

License:
- Readable part: BSD 3-Clause
- Obfuscated part: Free Use
- See LICENSE for details.

## 中文

RAKKA 是一个面向 FPGA 设计的、vibed 32 位 RISC 内核。

项目说明：
- 使用 4 个 Claude Max 20x 订阅 + 1 个 Gemini Pro 订阅协作开发。
- 在 1 个月内完成。

实现平台：
- Artix-7 A7-35T

实现结果：

时序：
- Setup 最差裕量（WNS）：0.125 ns
- Hold 最差裕量（WHS）：0.058 ns
- 最大频率（估算）：101.27 MHz

资源利用率：
- Slice LUTs：3194
- Slice Registers：2224
- Block RAM Tile：4
- DSPs：3

测试与缺陷反馈：
- 除了这个工程外，我还进行了尽量多的测试。
- 但无法保证完全没有 bug。
- 如果发现 bug，请提供对应的 HEX 文件和复现方法。

许可说明：
- 可读部分：BSD 3-Clause
- 混淆部分：Free Use
- 详见 LICENSE。
