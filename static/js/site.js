(function () {
  'use strict';

  var root = document.documentElement;
  var themeToggle = document.querySelector('[data-theme-toggle]');
  var menuToggle = document.querySelector('[data-menu-toggle]');
  var nav = document.querySelector('[data-nav]');
  var header = document.querySelector('[data-header]');
  var backToTop = document.querySelector('[data-back-to-top]');

  function setTheme(theme, persist) {
    root.dataset.theme = theme;
    root.style.colorScheme = theme;
    if (persist) localStorage.setItem('moji-theme', theme);
  }

  if (themeToggle) {
    themeToggle.addEventListener('click', function () {
      setTheme(root.dataset.theme === 'dark' ? 'light' : 'dark', true);
    });
  }

  var scheme = window.matchMedia('(prefers-color-scheme: dark)');
  scheme.addEventListener('change', function (event) {
    if (!localStorage.getItem('moji-theme')) setTheme(event.matches ? 'dark' : 'light', false);
  });

  function closeMenu() {
    if (!menuToggle || !nav) return;
    nav.classList.remove('open');
    menuToggle.setAttribute('aria-expanded', 'false');
    menuToggle.setAttribute('aria-label', '打开菜单');
    document.body.classList.remove('nav-open');
  }

  if (menuToggle && nav) {
    menuToggle.addEventListener('click', function () {
      var open = menuToggle.getAttribute('aria-expanded') === 'true';
      menuToggle.setAttribute('aria-expanded', String(!open));
      menuToggle.setAttribute('aria-label', open ? '打开菜单' : '关闭菜单');
      nav.classList.toggle('open', !open);
      document.body.classList.toggle('nav-open', !open);
    });
    nav.addEventListener('click', function (event) {
      if (event.target.closest('a')) closeMenu();
    });
    window.addEventListener('resize', function () {
      if (window.innerWidth > 840) closeMenu();
    });
  }

  document.addEventListener('keydown', function (event) {
    if (event.key === 'Escape') closeMenu();
  });

  function onScroll() {
    if (header) header.classList.toggle('scrolled', window.scrollY > 12);
  }
  onScroll();
  window.addEventListener('scroll', onScroll, { passive: true });

  if (backToTop) {
    backToTop.addEventListener('click', function () {
      window.scrollTo({ top: 0, behavior: 'smooth' });
    });
  }

  var copyIcon = '<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect width="14" height="14" x="8" y="8" rx="2"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/></svg>';
  var checkIcon = '<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m20 6-11 11-5-5"/></svg>';

  document.querySelectorAll('[data-article-body] pre').forEach(function (pre) {
    var code = pre.querySelector('code');
    if (!code) return;
    var button = document.createElement('button');
    button.className = 'icon-button code-copy';
    button.type = 'button';
    button.title = '复制代码';
    button.setAttribute('aria-label', '复制代码');
    button.innerHTML = copyIcon;
    button.addEventListener('click', async function () {
      try {
        await navigator.clipboard.writeText(code.innerText);
        button.innerHTML = checkIcon;
        button.title = '已复制';
        button.setAttribute('aria-label', '已复制');
        window.setTimeout(function () {
          button.innerHTML = copyIcon;
          button.title = '复制代码';
          button.setAttribute('aria-label', '复制代码');
        }, 1800);
      } catch (_) {
        button.title = '复制失败';
      }
    });
    pre.appendChild(button);
  });

  var shareButton = document.querySelector('[data-share]');
  if (shareButton) {
    var shareOriginal = shareButton.innerHTML;
    shareButton.addEventListener('click', async function () {
      var data = { title: shareButton.dataset.title, url: shareButton.dataset.url };
      try {
        if (navigator.share) {
          await navigator.share(data);
          return;
        }
        await navigator.clipboard.writeText(data.url);
        shareButton.classList.add('copied');
        shareButton.textContent = '链接已复制';
        window.setTimeout(function () {
          shareButton.classList.remove('copied');
          shareButton.innerHTML = shareOriginal;
        }, 1800);
      } catch (error) {
        if (error.name !== 'AbortError') shareButton.textContent = '分享失败';
      }
    });
  }

  var tocLinks = Array.from(document.querySelectorAll('.article-toc a'));
  if (tocLinks.length && 'IntersectionObserver' in window) {
    var headings = tocLinks.map(function (link) {
      try { return document.querySelector(decodeURI(link.hash)); } catch (_) { return null; }
    }).filter(Boolean);
    var observer = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (!entry.isIntersecting) return;
        tocLinks.forEach(function (link) { link.classList.remove('active'); });
        var active = tocLinks.find(function (link) { return decodeURI(link.hash).slice(1) === entry.target.id; });
        if (active) active.classList.add('active');
      });
    }, { rootMargin: '-20% 0px -68% 0px' });
    headings.forEach(function (heading) { observer.observe(heading); });
  }
})();
