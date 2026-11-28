# 首页开始过场恢复

`feature/restore-start-transition`：首页 `LoadingOverlay` 单独覆盖 `dim_strength = 0.42`，恢复历史首页原暗度，下降过场继续可见，保留原五豆动画及信号时序。程序启动和回首页使用的黑屏五豆加载参数不变。

原生 ANGLE 的 `main_menu_start_visible` 在1280×720默认窗口与全屏检查开始后遮罩透明度、下降相机移动、五豆播放及屏幕中部实际像素仍有场景颜色，通过；后台正式场景预载完成后才退出验证，避免未完成线程在测试退出时产生资源加载错误。引擎退出仍报告已有ObjectDB泄漏日志。
开场完整相机交接 main_menu_camera_handoff 无窗口回归通过；该模式仍有已有设置弹窗 shader compiler 日志。
