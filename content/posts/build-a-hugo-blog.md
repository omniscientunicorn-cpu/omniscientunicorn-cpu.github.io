---
title: "把个人网站重新交给自己"
slug: "build-a-hugo-blog"
date: 2026-08-08T09:30:00+08:00
description: "用 Hugo 和 GitHub Pages 搭建一套轻量、透明、能够长期维护的写作系统。"
summary: "平台会变化，流量会迁移，但一份可导出的 Markdown 和一个属于自己的域名，可以让写作重新变得踏实。"
cover:
  image: "/images/post-build.jpg"
  alt: "桌面上的笔记本电脑与代码"
  caption: "Photo via Unsplash"
tags: ["Hugo", "GitHub Pages", "写作"]
categories: ["开发"]
featured: true
ShowToc: true
---

每隔几年，我们都会重新讨论一次“个人网站还有没有必要”。答案其实不在访问量，而在控制权：文章用什么格式保存、链接是否长期有效、页面上出现什么，都应该由作者决定。

<!--more-->

## 为什么是静态网站

静态网站的价值并不只是快。它把系统压缩成了三个容易理解的部分：Markdown 内容、负责生成页面的模板，以及任何 HTTP 服务器都能托管的文件。

这意味着它几乎没有运行时维护成本：

- 不需要数据库，也没有定期升级服务端的压力；
- 每次修改都进入 Git 历史，内容和代码可以一起回退；
- 构建结果只是 HTML、CSS 和少量 JavaScript，迁移平台很轻松。

> 简单不是功能少，而是每一层都可以被看见、被理解、被替换。

## 建立内容模型

我习惯先定义文章需要哪些信息，再开始做页面。Hugo 的 Front Matter 很适合承担这件事：

```yaml
---
title: "把个人网站重新交给自己"
date: 2026-08-08
description: "一篇文章的简短介绍"
tags: ["Hugo", "写作"]
featured: true
---
```

字段不必多，但应该稳定。`description` 用于搜索结果和分享摘要，`tags` 建立文章之间的联系，`featured` 只决定首页展示，不影响内容本身。

## 让部署成为默认动作

写作系统最容易失败的地方，是发布步骤太麻烦。理想状态下，推送到主分支就是全部操作。

```yaml
- name: Build with Hugo
  run: hugo --minify --baseURL "${{ steps.pages.outputs.base_url }}/"
```

GitHub Actions 会在云端安装 Hugo、生成站点并交给 Pages。这样既不需要手动上传 `public` 目录，也不会把构建产物混进内容仓库。

## 接下来写什么

网站完成只是开始。比主题、动效和统计数字更重要的，是建立一个低阻力的写作节奏：先写下真正解决过的问题，再逐步整理成别人也能复用的经验。
