# 陈静

一个极简的个人博客，使用 **Hugo** 构建。文章直接写成 Markdown，放入 `content/posts/` 即可；推送到 GitHub 的 `main` 分支后，GitHub Actions 会自动构建并发布到 GitHub Pages。

## 本地预览

需要 Hugo Extended 0.148.2。仓库内若已包含本地 Hugo，可运行：

```powershell
.\.tools\hugo\hugo.exe server -D
```

然后访问 `http://localhost:1313/`。

## 写文章

在 `content/posts/` 新建 Markdown 文件，例如 `hello.md`：

```markdown
---
title: "第一篇文章"
date: 2026-12-05
---

正文写在这里。

![图片说明](./photo.jpg)
```

运行 `prepare-images.cmd`（发布时 `deploy.cmd` 会自动运行）后，脚本会把本地图片复制到 `static/images/posts/<文章名>/`，并将文章中的引用改为站内路径。远程图片也会下载到这里，下载失败或返回的不是图片时保留原链接。

脚本也能处理 Typora 缩放图片后生成的 `<img src="..." style="zoom: 15%;" />`，包括同一行的多张图片。它只替换 `src` 中的路径，保留图片说明和缩放比例。

预览和发布时，Hugo 会为 `static/images/posts/` 中被文章引用的 PNG、JPG 和 JPEG 原图生成多种宽度的 WebP。浏览器会根据屏幕分辨率和每行图片数量选择尺寸，靠近阅读位置时再加载后面的图片。原图和文章里的路径会保留，不需要手动压缩或提交生成的图片缓存。

本地图片可以用 Typora 粘贴生成的 Windows 绝对路径、相对路径或以 `/` 开头的站内路径。路径里有空格时，可写成 `![图片说明](<./照片 1.png>)`。相对路径先从文章所在目录查找，再从博客根目录查找。站内路径从 `static/` 查找。

原路径失效时，脚本会在文章所在目录、博客根目录、`static/`、当前文章的图片目录和 `%APPDATA%\Typora\typora-user-images` 中尝试查找。它会优先匹配原来的子目录，再按文件名查找。如果找不到图片，或同一轮找到的同名图片内容不同，脚本会保留原链接并提示。

## 发布

双击 `deploy.cmd`，或在命令行运行：

```cmd
deploy.cmd "更新博客内容"
```

脚本会先整理文章图片，再提交本次修改，把本地 `main` 上所有尚未上传的提交一起推送到 `origin/main`。上次推送失败后，直接重新运行 `deploy.cmd` 即可。即使没有新改动，脚本也会继续推送已有提交。

每次通过 HTTPS 推送前，脚本都会读取 Windows 为远端地址选用的系统代理。代理只对本次推送生效。系统未启用代理或已设为绕过时，脚本使用 Git 默认连接。遇到代理连接超时等网络错误时，会改用 Git 默认连接重试一次。

推送成功后，`.github/workflows/hugo.yaml` 会自动运行并更新 GitHub Pages。首次使用时，请确认仓库 GitHub Pages 的发布来源设置为 **GitHub Actions**，且本机 Git 已配置 GitHub 写入权限。
