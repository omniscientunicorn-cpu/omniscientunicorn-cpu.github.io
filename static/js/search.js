(function () {
  'use strict';

  var panel = document.querySelector('[data-search]');
  if (!panel) return;

  var form = panel.querySelector('[data-search-form]');
  var input = panel.querySelector('[data-search-input]');
  var summary = panel.querySelector('[data-search-summary]');
  var results = panel.querySelector('[data-search-results]');
  var index = null;
  var timer = null;

  function normalize(value) {
    return String(value || '').normalize('NFKC').toLocaleLowerCase('zh-CN');
  }

  async function loadIndex() {
    if (index) return index;
    var response = await fetch(panel.dataset.indexUrl);
    if (!response.ok) throw new Error('Search index unavailable');
    index = await response.json();
    return index;
  }

  function score(item, terms) {
    var title = normalize(item.title);
    var summaryText = normalize(item.summary);
    var content = normalize(item.content);
    var tags = normalize((item.tags || []).join(' '));
    var total = 0;
    for (var i = 0; i < terms.length; i += 1) {
      var term = terms[i];
      var termScore = 0;
      if (title === term) termScore += 160;
      else if (title.includes(term)) termScore += 90;
      if (tags.includes(term)) termScore += 55;
      if (summaryText.includes(term)) termScore += 30;
      if (content.includes(term)) termScore += 8;
      if (!termScore) return 0;
      total += termScore;
    }
    return total;
  }

  function createResult(item) {
    var article = document.createElement('article');
    article.className = 'search-result';
    var meta = document.createElement('div');
    var date = document.createElement('time');
    date.dateTime = item.date;
    date.textContent = item.dateText;
    var separator = document.createElement('span');
    separator.textContent = '·';
    var tags = document.createElement('span');
    tags.textContent = (item.tags || []).join(' / ');
    meta.append(date, separator, tags);
    var heading = document.createElement('h2');
    var link = document.createElement('a');
    link.href = item.permalink;
    link.textContent = item.title;
    heading.appendChild(link);
    var description = document.createElement('p');
    description.textContent = item.summary;
    article.append(meta, heading, description);
    return article;
  }

  function render(items, query) {
    results.replaceChildren();
    if (!items.length) {
      var empty = document.createElement('p');
      empty.className = 'search-empty';
      empty.textContent = '没有找到与“' + query + '”相关的文章';
      results.appendChild(empty);
      summary.textContent = '0 条结果';
      return;
    }
    summary.textContent = '“' + query + '”的 ' + items.length + ' 条结果';
    items.forEach(function (item) { results.appendChild(createResult(item)); });
  }

  async function search() {
    var query = input.value.trim();
    var url = new URL(window.location.href);
    if (query) url.searchParams.set('q', query);
    else url.searchParams.delete('q');
    history.replaceState(null, '', url);
    if (!query) {
      window.location.reload();
      return;
    }
    summary.textContent = '搜索中…';
    try {
      var data = await loadIndex();
      var terms = normalize(query).split(/\s+/).filter(Boolean);
      var matches = data.map(function (item) {
        return { item: item, score: score(item, terms) };
      }).filter(function (entry) {
        return entry.score > 0;
      }).sort(function (a, b) {
        return b.score - a.score || b.item.date.localeCompare(a.item.date);
      }).slice(0, 20).map(function (entry) {
        return entry.item;
      });
      render(matches, query);
    } catch (_) {
      summary.textContent = '搜索暂时不可用';
    }
  }

  form.addEventListener('submit', function (event) {
    event.preventDefault();
    window.clearTimeout(timer);
    search();
  });
  input.addEventListener('input', function () {
    window.clearTimeout(timer);
    timer = window.setTimeout(search, 180);
  });
  input.addEventListener('keydown', function (event) {
    if (event.key === 'Escape') {
      input.value = '';
      input.blur();
      var url = new URL(window.location.href);
      url.searchParams.delete('q');
      window.location.href = url;
    }
  });
  var initialQuery = new URLSearchParams(window.location.search).get('q');
  if (initialQuery) {
    input.value = initialQuery;
    search();
  }
})();
