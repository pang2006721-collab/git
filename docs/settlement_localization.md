# 结算原画多语言

`feature/localized-settlement-art` 使用用户「框的各种语言.zip」里的PSD像素图层，接入中/英/韩/西四语：两段恭喜/回顾引言和地狱、海洋、森林、天空四段次数文案。PNG导出及PSD像素层均是镜像，提取时仅透明裁边和左右翻正，不重绘、不改字。PNG包缺的海洋英文、天空西班牙文及引言在PSD隐藏层中齐全。小叉叉是设置参考图，本任务不改它。

`settlement_localization.gd` 监听既有GameSettings.changed，仅语言索引实际改变时替换当前语言原画；首次进入结算就读取设置。原回放框和等比录像不变，背景材质用同坐标原底图清掉旧中文文案，再叠对应语言。每段横线位置来自原图像素分析，各关数字按各语言留白单独定位、限制宽度，保持原统计公式（死亡数+1）和数字回弹。标题和数字裁掉透明大画布，避免读取原有十张1920×5000数字整图。

- `art_sources/settlement_languages/source.zip` 保存原包；provenance.json记录图层、裁切、翻正、SHA256。
- `tools/extract_settlement_languages.py` 从原包PSD重新导出34张紧凑PNG及layout.json；依赖Pillow、numpy、psd-tools、scipy。
- 桌面 `框的各种语言_已翻正.zip`：原包十张文字PNG保持原画布大小并翻正；补充PSD里的海洋英文、天空西班牙文和三语引言；小叉叉和原PSD明确存于未修改目录。

验证：逐张检查四语16段实际渲染，方向正确、无旧中文重影、数字与横线对应。`localized_settlement` 用独立测试设置路径、实际cycle_language接口遍历四语，检查标题/四关文案、数字宽度位置、统计不变、回放存在、同语言通知不重复替换；原生ANGLE通过。`settlement_descent`统计与时间线回归通过；`settlement_replay_display` 默认窗口/全屏逐关像素显示检查通过。翻正压缩包十张PNG逐像素双翻回验与原图一致，原包不修改。
