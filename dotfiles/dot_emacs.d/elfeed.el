(use-package elfeed
  :ensure (:wait t)
  :commands (elfeed)
  :custom
  (elfeed-feeds
   '(("https://news.ycombinator.com/rss" hackernews)
     ("https://feeds.bbci.co.uk/news/rss.xml" bbc)))
  (elfeed-search-filter "@2-weeks")
  (elfeed-search-separator-date-format nil)
  :config
  (require 'elfeed-search)

  (set-face-attribute 'elfeed-search-date-face nil
                      :inherit 'font-lock-comment-face)
  (set-face-attribute 'elfeed-search-title-face nil
                      :inherit 'font-lock-doc-face)
  (set-face-attribute 'elfeed-search-unread-title-face nil
                      :inherit 'font-lock-variable-name-face :weight 'bold)
  (set-face-attribute 'elfeed-search-feed-face nil
                      :inherit 'font-lock-keyword-face :weight 'bold)

  (defun my/elfeed-feed-short-name (entry)
    (let* ((feed (elfeed-entry-feed entry))
           (tags (elfeed-entry-tags entry))
           (title (or (and feed (elfeed-feed-title feed)) "")))
      (cond
       ((memq 'hackernews tags) "HN")
       ((memq 'bbc tags) "BBC")
       ((string-match-p "Hacker News" title) "HN")
       ((string-match-p "BBC" title) "BBC")
       ((not (string-empty-p title))
        (upcase (substring title 0 (min 4 (length title)))))
       (t "FEED"))))

  (defun my/elfeed-active-label ()
    (let ((f (or elfeed-search-filter "")))
      (cond
       ((string-match-p "\\+hackernews\\b" f) "HACKER")
       ((string-match-p "\\+bbc\\b" f) "BBC")
       (t "ALL FEEDS"))))

  (defun my/elfeed-header ()
    (concat
     (propertize (format "  ◈ %-8s  " (my/elfeed-active-label))
                 'face 'font-lock-keyword-face)
     "  "
     (elfeed-search--header)))

  (setq elfeed-search-header-function #'my/elfeed-header)

  (defun my/elfeed-print-entry (entry)
    (let* ((unread (elfeed-tagged-p 'unread entry))
           (date (format-time-string
                  "%b %d"
                  (seconds-to-time (elfeed-entry-date entry))))
           (feed-label (my/elfeed-feed-short-name entry))
           (title (or (elfeed-entry-title entry) "Untitled"))
           (width (max 20 (- (window-body-width) 24))))
      (insert
       (propertize (if unread "●" "○")
                   'face (if unread
                             'font-lock-string-face
                           'font-lock-comment-face))
       "  "
       (propertize date 'face 'elfeed-search-date-face)
       "   "
       (propertize (format "%-3s" feed-label) 'face 'elfeed-search-feed-face)
       "   "
       (propertize
        (truncate-string-to-width title width nil nil "…")
        'face (if unread
                  'elfeed-search-unread-title-face
                'elfeed-search-title-face)))))

  (setq elfeed-search-print-entry-function
        #'my/elfeed-print-entry)

  (defun my/elfeed-style ()
    (setq-local line-spacing 0.25)
    (face-remap-add-relative 'default :inherit 'default)
    (hl-line-mode 1))

  (add-hook 'elfeed-search-mode-hook #'my/elfeed-style)

  (defun my/hn ()
    (interactive)
    (elfeed)
    (elfeed-update)))
