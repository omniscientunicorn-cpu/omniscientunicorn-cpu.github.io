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

图片可先放在 Markdown 文件旁边，也可以直接引用网站图片。运行 `prepare-images.cmd`（或运行 `deploy.cmd` 发布时自动执行）后，本地图片会被复制，远程图片会被下载到 `static/images/posts/<文章名>/`，Markdown 图片路径也会改为对应的站点路径。下载失败或返回的不是图片时，原始远程链接会保留。

## 发布

双击 `deploy.cmd`，或在命令行运行：

```cmd
deploy.cmd "更新博客内容"
```

脚本会先整理文章图片，再提交所有更改并推送到 `origin/main`。推送成功后，`.github/workflows/hugo.yaml` 会自动运行并更新 GitHub Pages。首次使用时，请确认仓库 GitHub Pages 的发布来源设置为 **GitHub Actions**，且本机 Git 已配置 GitHub 写入权限。
