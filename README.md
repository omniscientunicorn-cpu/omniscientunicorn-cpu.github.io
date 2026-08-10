# 墨迹

汉语言文学专业本科生余昶的作品集与博客，记录文学写作、阅读札记和持续展开的思考。

线上地址：[https://omniscientunicorn-cpu.github.io/](https://omniscientunicorn-cpu.github.io/)

## 内容结构

- `content/posts/`：作品与文章
- `content/about.md`：作者介绍
- `layouts/`：Hugo 页面模板
- `static/`：样式、脚本与图片

## 本地预览

需要 Hugo Extended `0.148.0` 或更高版本：

```powershell
.\.tools\hugo\hugo.exe server -D
```

打开 `http://localhost:1313/`。

## 发布

推送到 `main` 后，GitHub Actions 会自动构建并发布到 GitHub Pages。`public/` 是生成目录，不需要提交。
