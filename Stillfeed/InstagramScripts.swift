import Foundation

/// The rules that clean up instagram.com, run inside the page.
///
/// Speed matters more than anything here: the styles go in before the page
/// draws (document start), the page is watched with one throttled observer,
/// and nothing polls in a tight loop.
enum InstagramScripts {

    /// Runs at document start: the settings and the styles, before anything is drawn.
    static func early(settingsJSON: String) -> String {
        """
        (function () {
          window.__stillfeedSettings = \(settingsJSON);
          var css = `\(css)`;
          function addStyle() {
            if (document.getElementById('stillfeed-style')) return;
            var style = document.createElement('style');
            style.id = 'stillfeed-style';
            style.textContent = css;
            (document.head || document.documentElement).appendChild(style);
          }
          addStyle();
          document.addEventListener('DOMContentLoaded', addStyle);
          var s = window.__stillfeedSettings, root = document.documentElement;
          root.classList.toggle('sf-hide-stories', !!s.hideStories);
          root.classList.toggle('sf-hide-comments', !!s.hideComments);
          root.classList.toggle('sf-hide-feed', !!s.hideFeed);
          root.classList.toggle('sf-dms-only', !!s.dmsOnly);
          root.classList.toggle('sf-gray', !!s.grayscale);
        })();
        """
    }

    /// Styles keyed on classes of <html>, so a setting switches without a reload.
    /// Selectors use link targets, which change less often than Instagram's class names.
    static let css = """
    a[href="/reels/"], a[href$="/reels/"], a[href^="/reels/?"] { display: none !important; }
    html.sf-gray body { filter: grayscale(1); }
    html.sf-hide-comments a[href$="/comments/"] { display: none !important; }
    html.sf-hide-feed.sf-home main article { display: none !important; }
    html.sf-dms-only a[href="/"], html.sf-dms-only a[href^="/?"], html.sf-dms-only a[href="/explore/"],
    html.sf-dms-only a[href="/explore/search/"] { display: none !important; }
    html.sf-explore main a[href*="/p/"], html.sf-explore main a[href*="/reel/"] { display: none !important; }
    .sf-nav { z-index: 2147483000 !important; }
    .sf-hidden { display: none !important; }
    """

    /// Runs at document end: follows the page as Instagram changes it.
    static let main = """
    (function () {
      if (window.__stillfeedMain) return;
      window.__stillfeedMain = true;

      var root = document.documentElement;
      var post = function (msg) {
        try { window.webkit.messageHandlers.stillfeed.postMessage(msg); } catch (e) {}
      };
      var settings = function () { return window.__stillfeedSettings || {}; };

      // ---- Where a page may go (same rules as InstagramRules.swift) ----
      var DMS_ALLOWED = ['/direct/', '/accounts/', '/challenge/', '/two_factor', '/auth_platform/', '/privacy/checks/', '/consent/'];
      function norm(p) { return p.endsWith('/') ? p : p + '/'; }
      function isReel(p) { return /^\\/(reel|reels)\\/[^/]+\\/$/.test(p); }
      function redirectFor(loc) {
        var s = settings(), p = norm(loc.pathname), q = loc.search || '';
        if (s.dmsOnly && !DMS_ALLOWED.some(function (a) { return p.indexOf(a) === 0; })) return '/direct/inbox/';
        if (p === '/reels/') return s.followingFeed ? '/?variant=following' : '/';
        var parts = p.split('/').filter(Boolean);
        if (parts.length === 2 && parts[1] === 'reels') return '/' + parts[0] + '/';
        if (p !== '/explore/' && p.indexOf('/explore/') === 0 && p.indexOf('/explore/search/') !== 0 &&
            p.indexOf('/explore/tags/') !== 0 && p.indexOf('/explore/locations/') !== 0) return '/explore/search/';
        if (s.hideComments && /\\/comments\\/$/.test(p)) return p.replace(/comments\\/$/, '');
        if (s.followingFeed && p === '/' && q.indexOf('variant=following') === -1) return '/?variant=following';
        return null;
      }

      // ---- Route changes made without a page load ----
      var lastPath = norm(location.pathname);
      function onRoute() {
        var p = norm(location.pathname);
        // One Reel at a time: a Reel opened from a chat or a post plays, but
        // swiping on to the next one goes back instead.
        if (isReel(lastPath) && isReel(p) && p !== lastPath) {
          lastPath = p;
          history.back();
          post({ type: 'blocked', what: 'next-reel' });
          return;
        }
        var target = redirectFor(location);
        if (target) { location.replace(target); return; }
        lastPath = p;
        root.classList.toggle('sf-home', p === '/');
        root.classList.toggle('sf-explore', p === '/explore/');
        schedule();
      }
      ['pushState', 'replaceState'].forEach(function (name) {
        var original = history[name];
        history[name] = function () {
          var result = original.apply(this, arguments);
          setTimeout(onRoute, 0);
          return result;
        };
      });
      window.addEventListener('popstate', function () { setTimeout(onRoute, 0); });

      // ---- Cleaning the page, at most once per frame ----
      var AD_WORDS = ['Gesponsert', 'Sponsored', 'Anzeige'];
      var SUGGEST_WORDS = ['Vorgeschlagen für dich', 'Vorschläge für dich', 'Suggested for you',
                           'Vorgeschlagene Beiträge', 'Suggested posts', 'Vorgeschlagene Reels', 'Suggested reels'];
      function headerText(article) {
        var header = article.querySelector('header');
        return ((header && header.innerText) || article.innerText || '').slice(0, 300);
      }
      function cleanArticles() {
        if (!settings().hideSuggested) return;
        var articles = document.querySelectorAll('article:not([data-sf-checked])');
        for (var i = 0; i < articles.length; i++) {
          var a = articles[i];
          a.setAttribute('data-sf-checked', '1');
          var text = headerText(a);
          if (AD_WORDS.concat(SUGGEST_WORDS).some(function (w) { return text.indexOf(w) !== -1; })) {
            a.classList.add('sf-hidden');
          }
        }
      }
      function lowestCommonAncestor(nodes) {
        if (!nodes.length) return null;
        var node = nodes[0];
        while (node && !nodes.every(function (n) { return node.contains(n); })) node = node.parentElement;
        return node;
      }
      function cleanStories() {
        var tray = document.querySelector('[data-sf-stories]');
        if (!tray && root.classList.contains('sf-home')) {
          var links = Array.prototype.slice.call(document.querySelectorAll('main a[href*="/stories/"]'));
          if (links.length >= 2) {
            tray = lowestCommonAncestor(links);
            if (tray && tray.tagName !== 'MAIN' && !tray.querySelector('article')) tray.setAttribute('data-sf-stories', '1');
            else tray = null;
          }
        }
        if (tray) tray.classList.toggle('sf-hidden', !!settings().hideStories);
      }

      // ---- Counting posts actually seen ----
      var seen = new WeakSet();
      var counter = 'IntersectionObserver' in window ? new IntersectionObserver(function (entries) {
        entries.forEach(function (e) {
          if (e.isIntersecting && !seen.has(e.target) && !e.target.classList.contains('sf-hidden')) {
            seen.add(e.target);
            post({ type: 'post' });
          }
        });
      }, { threshold: 0.6 }) : null;
      function watchPosts() {
        if (!counter || !root.classList.contains('sf-home')) return;
        var articles = document.querySelectorAll('main article:not([data-sf-counted])');
        for (var i = 0; i < articles.length; i++) {
          var a = articles[i];
          // Only real posts: they contain a photo or video.
          if (!a.querySelector('img, video')) continue;
          a.setAttribute('data-sf-counted', '1');
          counter.observe(a);
        }
      }

      // ---- The bottom bar: always on top, and no gap where Reels was ----
      function fixNav() {
        var nav = document.querySelector('.sf-nav');
        if (nav && nav.isConnected) return;
        var dm = document.querySelector('a[href^="/direct/"]');
        for (var x = dm; x && x !== document.body; x = x.parentElement) {
          if (getComputedStyle(x).position === 'fixed') { nav = x; break; }
        }
        if (!nav) return;
        nav.classList.add('sf-nav');
        nav.querySelectorAll('a[href*="/reels/"]').forEach(function (reels) {
          var item = reels;
          while (item.parentElement && item.parentElement !== nav && !item.parentElement.querySelector('a[href^="/direct/"]')) {
            item = item.parentElement;
          }
          item.classList.add('sf-hidden');
        });
      }

      var pending = false;
      function schedule() {
        if (pending) return;
        pending = true;
        requestAnimationFrame(function () {
          pending = false;
          fixNav();
          cleanArticles();
          cleanStories();
          watchPosts();
        });
      }
      new MutationObserver(schedule).observe(document.documentElement, { childList: true, subtree: true });

      // ---- Settings changed in the app: apply without reloading ----
      window.__stillfeedApply = function (s) {
        window.__stillfeedSettings = s;
        root.classList.toggle('sf-hide-stories', !!s.hideStories);
        root.classList.toggle('sf-hide-comments', !!s.hideComments);
        root.classList.toggle('sf-hide-feed', !!s.hideFeed);
        root.classList.toggle('sf-dms-only', !!s.dmsOnly);
        root.classList.toggle('sf-gray', !!s.grayscale);
        if (!s.hideSuggested) {
          document.querySelectorAll('article.sf-hidden').forEach(function (a) { a.classList.remove('sf-hidden'); });
        }
        document.querySelectorAll('article[data-sf-checked]').forEach(function (a) { a.removeAttribute('data-sf-checked'); });
        onRoute();
      };

      onRoute();
    })();
    """
}
