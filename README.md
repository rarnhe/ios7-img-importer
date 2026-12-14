# iOS 7 USB 图片导入器

原生 Objective-C / UIKit / AssetsLibrary / ImageIO 应用，面向越狱 iPad Air 1 (iOS 7)。启动自动扫描已挂载 USB 根目录的**一级子文件夹**，按自然文件名排序，逐张串行导入 JPG/JPEG/PNG 图片到同名系统相册。空文件夹跳过，同名相册复用。前台每文件夹完成后显示一个依次排列的 UIAlertView，后台用 UILocalNotification，显示相册名称和成功、失败数量。

## 构建

使用 Theos、arm64、iOS 10.3 SDK 和 **最低 iOS 7.0**：`make clean package FINALPACKAGE=1`。生成 `packages/*.ipa`，GitHub Actions 在 Linux runner 通过 Theos 进行真正的 iOS 交叉编译，并运行 `scripts/test.py --require-ipa` 检查产物。禁止使用 iOS 15+ rootless 方案。IPA 在越狱 iOS 7 安装可能需要兼容的签名/安装环境。

## USB 挂载目录

本工具**不提供 USB 驱动或挂载功能**，需要相机连接套件 (CCK) 与越狱系统既有挂载能力。默认尝试：

- `/var/mnt/mount1`
- `/private/var/mnt/mount1`
- `/var/mnt/USB`
- `/mnt/USB`
- `/Volumes/USB`

如果实际挂载在别的位置，可以用 iFile 在本应用沙盒的 `Documents/USBRoot.txt` 文件中写入**一行绝对挂载目录路径**（不需要结尾斜线）；这条路径会优先尝试。注意沙盒权限可能使普通 IPA 无法读取这些目录，不能以 CI 结果代替 iOS7 真机测试。

## 框架

- `Foundation.framework`：文件访问与自然排序；
- `AssetsLibrary.framework`：创建/复用相册、写入原始图片数据并加入相册；
- `ImageIO.framework`：缩略图级有效性校验与原始元数据读取；
- `UIKit.framework`：单图标 App、原生通知和前台对话框。

## 限制

- 原始数据写入，不通过 UIImage 重编码；系统照片库是否调整元数据需要真机验证。
- 按自然顺序串行写入，但相册最终显示顺序不受 AssetsLibrary 保证。
- 没有自动去重，重复运行可能导入重复图片。
- 已写入相机胶卷但加入相册失败的照片，可能留在相机胶卷内。
- 尽量保持前台运行；iOS 7 不保证后台可以继续导入。
- 运行后没有设置按钮或相册列表，只有空白窗口与导入完成的提示。
- 文件夹成功/失败数量仅在照片成功加入对应相册后更新。

## 双轨测试

`python3 scripts/test.py` 将结果写入 `test_report.md`，即使出现失败也能生成报告。GitHub Actions 运行静态检查和真实 Theos IPA 构建及 ZIP 结构核验。USB 挂载、照片权限与系统照片 App 展示顺序需要 iOS7 真机另行验证。
