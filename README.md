# iOS 7 USB 图片导入器

面向越狱 iPad Air 1（iOS 7）的原生 Objective-C 应用。启动后扫描**已挂载且应用可读取的 USB 目录**的一级子文件夹，跳过不含 JPG/JPEG/PNG 的文件夹。按自然文件名排序、逐张串行导入系统照片库，加入文件夹同名的系统相册。每处理完一个文件夹弹出提示（前台 UIAlertView，后台 UILocalNotification），显示相册名及成功/失败张数。

## 依赖

- Foundation.framework：目录枚举、文件读取、自然排序
- AssetsLibrary.framework：查找/创建相册、写入图片、添加资源
- ImageIO.framework：验证图片及读取元数据
- UIKit.framework：App 入口、唯一图标、前台完成提示和 iOS 7 本地通知

## 安装与使用

使用 Theos 的 iOS 9.3 SDK（部署目标 **iOS 7.0**）运行 `make clean package FINALPACKAGE=1`，生成 `packages/*.ipa`。编译目标为 arm64，传统 rootful 环境；不使用 iOS 15+ rootless scheme。IPA 安装需要越狱环境中适用于 iOS 7 的安装/签名机制。安装后点击唯一 App 图标即开始导入，不需要点击其他按钮。

USB 挂载不是 App 的功能：先使用 Lightning CCK 和越狱环境可用的 USB 挂载工具将 U 盘挂载到 `/var/mnt/mount1`、`/var/mnt/USB`、`/mnt/USB` 或 `/Volumes/USB`，或者自行调整 `src/USBScanner.m`。IPA 沙盒可能阻止访问挂载点；需要在实际设备上确认权限，不能将 CI 编译成功理解为 USB 访问成功。

## 已知限制

- 系统照片 App 展示顺序受照片时间元数据影响。程序保证输入自然排序及异步串行导入，但**不保证相册最终展示顺序**。
- 复用同名相册；不自动去重，重复运行可能添加重复照片。
- 若照片已写入相机胶卷，但加入目标相册失败，该照片可能保留在相机胶卷中。
- 逐张读取数据，避免一次性加载所有图片；无法避免超过内存限制的异常大图片。
- 外接 U 盘断开、照片库权限拒绝等失败计入每文件夹失败数。
- 如果没有可读图片文件夹，显示提示并停止本轮导入。
- 后台运行能否持续执行取决于 iOS 7 的系统生命周期限制。请尽量保持 App 在前台直到完成。

## 验证

`python3 scripts/test.py` 会刷新 `test_report.md`，即使失败仍写入报告。GitHub Actions 执行静态回归检查、Theos IPA 编译、IPA ZIP 结构检查，并把 IPA、构建日志和测试报告上传到构建 artifact。硬件、权限、照片库排序和通知显示必须通过 iOS 7 真机测试。
