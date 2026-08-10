# 墨迹

一个使用 Hugo 原生模板构建的中文博客，包含响应式布局、深浅色模式、本地全文搜索、文章目录、标签归档和 GitHub Pages 自动部署。模板、样式与交互均包含在仓库中，不依赖外部主题。

## 本地运行

本地需要安装 Hugo Extended `0.148.0` 或更高版本。

```powershell
git clone <仓库地址>
```

```powershell
hugo server -D
```

打开 `http://localhost:1313/`。

## 新建文章

```powershell
hugo new content posts/my-post.md
```

文章封面放入 `static/images/`，并在 Front Matter 中通过 `image` 引用。

## 部署

仓库包含 `.github/workflows/hugo.yaml`。推送到 `main` 后，在 GitHub 仓库的 **Settings > Pages > Build and deployment** 中选择 **GitHub Actions**，工作流会自动构建并发布。

站点名称、作者信息、邮件和 GitHub 地址统一在 `hugo.toml` 的 `[params]` 中修改。页面模板位于 `layouts/`，静态样式和交互位于 `static/`。

## 图片来源

示例封面图片来自 [Unsplash](https://unsplash.com/)，仅用于演示站点内容。
