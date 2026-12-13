(require 'ert)
(require 'cl-lib)
(require 'use-package)

(dolist (package '(org-window-habit org-super-agenda dash s ts ht))
  (let ((directory (expand-file-name (symbol-name package) "~/.emacs.d/elpaca/builds/")))
    (when (file-directory-p directory)
      (add-to-list 'load-path directory))))

(defvar kaizen-agenda-test-root
  (expand-file-name ".." (file-name-directory (or load-file-name buffer-file-name))))

(dolist (package '(org-habit org-window-habit org-super-agenda))
  (let ((use-package-ensure-function #'ignore))
    (with-temp-buffer
      (insert-file-contents
       (expand-file-name "dotfiles/dot_emacs.d/README.org" kaizen-agenda-test-root))
      (goto-char (point-min))
      (search-forward (format "(use-package %s\n" package))
      (goto-char (match-beginning 0))
      (let ((form (read (current-buffer))))
        (when-let* ((ensure (memq :ensure form)))
          (setcar (cdr ensure) nil))
        (eval form t)))))

(ert-deftest kaizen-agenda-window-habit-settings ()
  (should org-window-habit-mode)
  (should org-window-habit-repeat-to-scheduled)
  (should-not org-window-habit-repeat-to-deadline)
  (should-not org-habit-show-all-today)
  (should-not org-habit-show-habits-only-for-today)
  (should (eq (plist-get (nth 1 org-super-agenda-groups) :face) 'shadow)))

(ert-deftest kaizen-agenda-habit-graph-uses-theme-faces ()
  (let* ((now (encode-time 0 0 12 14 12 2026))
         (completed (encode-time 0 0 12 11 12 2026))
         (config "(:window-specs ((:duration (:days 1) :repetitions 1)))")
         (habit (org-window-habit-create-instance-from-config config (vector completed) now))
         (graph (org-window-habit-make-graph-display-string habit now)))
    (should (string-suffix-p "+..!" (substring-no-properties graph)))
    (should-not org-window-habit-show-streak)
    (dotimes (index (length graph))
      (should (memq (get-text-property index 'face graph) '(default shadow org-done org-todo))))
    (let* ((done (org-window-habit-create-instance-from-config config (vector now completed) now))
           (graph (org-window-habit-make-graph-display-string done now)))
      (should (string-suffix-p "+" graph))
      (should (eq (get-text-property (1- (length graph)) 'face graph) 'org-done)))
    (should (equal (my/org-window-habit-graph-assessment 1 1 0 'past habit nil) '(?- shadow)))))

(ert-deftest kaizen-agenda-completion-preserves-history-and-reschedules ()
  (dolist (fixture '((time "") (note "") (time " 14:00") (note " 14:00")))
    (let ((org-log-done 'note)
          (org-log-repeat (car fixture))
          (org-log-into-drawer t)
          (org-todo-keywords '((sequence "TODO" "|" "DONE"))))
      (save-window-excursion
        (with-temp-buffer
          (org-mode)
          (insert (format "* TODO Daily habit\nSCHEDULED: <%s%s .+1d>\n:PROPERTIES:\n:STYLE: habit\n:OWH_CONFIG: (:window-specs ((:duration (:days 1) :repetitions 1)))\n:END:\n:LOGBOOK:\n- State \"DONE\" from \"TODO\" [2025-01-01 Wed 12:00]\n:END:\n"
                          (format-time-string "%F %a") (cadr fixture)))
          (goto-char (point-min))
          (org-todo "DONE")
          (run-hooks 'post-command-hook)
          (when-let* ((note-buffer (get-buffer "*Org Note*")))
            (with-current-buffer note-buffer
              (insert "Completed")
              (org-store-log-note)))
          (goto-char (point-min))
          (should (equal (org-get-todo-state) "TODO"))
          (should (string-prefix-p
                   (format-time-string "<%F" (time-add nil (days-to-time 1)))
                   (org-entry-get nil "SCHEDULED")))
          (should (string-suffix-p (concat (cadr fixture) " .+1d>")
                                   (org-entry-get nil "SCHEDULED")))
          (should (eq (not (null (nth 2 (org-parse-time-string
                                         (org-entry-get nil "SCHEDULED") t))))
                      (not (string-empty-p (cadr fixture)))))
          (should-not (org-entry-get nil "DEADLINE"))
          (should (string-match-p "2025-01-01 Wed 12:00" (buffer-string)))
          (should (= (length (oref (org-habit-parse-todo) done-times)) 2)))))))

(ert-deftest kaizen-agenda-weekday-scheduling-skips-weekend ()
  (with-temp-buffer
    (org-mode)
    (insert "* TODO Weekday habit\nSCHEDULED: <2026-12-18 Fri .+1d>\n:PROPERTIES:\n:STYLE: habit\n:OWH_CONFIG: (:window-specs ((:duration (:days 1) :repetitions 1)) :only-days (:monday :tuesday :wednesday :thursday :friday))\n:END:\n:LOGBOOK:\n- State \"DONE\" from \"TODO\" [2026-12-18 Fri 12:00]\n:END:\n")
    (goto-char (point-min))
    (should (equal
             (format-time-string
              "%F" (org-window-habit-get-next-required-interval
                     (org-habit-parse-todo) (encode-time 0 0 12 18 12 2026)))
             "2026-12-21"))))

(ert-deftest kaizen-agenda-superagenda-renders-future-habits ()
  (let ((file (make-temp-file "kaizen-agenda-" nil ".org"))
        (org-agenda-window-setup 'current-window)
        (org-agenda-sticky nil))
    (unwind-protect
        (progn
          (with-temp-file file
            (insert "* TODO Future habit\nSCHEDULED: <2026-12-14 Mon .+1d>\n:PROPERTIES:\n:STYLE: habit\n:OWH_CONFIG: (:window-specs ((:duration (:days 1) :repetitions 1)))\n:END:\n* TODO Weekday habit\nSCHEDULED: <2026-12-11 Fri .+1d>\n:PROPERTIES:\n:STYLE: habit\n:OWH_CONFIG: (:window-specs ((:duration (:days 1) :repetitions 1)) :only-days (:monday :tuesday :wednesday :thursday :friday))\n:END:\n"))
          (let ((org-agenda-files (list file)))
            (save-window-excursion
              (dolist (date '("2026-12-14" "2026-12-19"))
                (org-agenda-list nil date 1)
                (with-current-buffer org-agenda-buffer-name
                  (should org-super-agenda-mode)
                  (should (string-match-p "Habit" (buffer-string)))
                  (should (string-match-p "Future habit" (buffer-string)))
                  (should (eq (not (null (string-match-p "Weekday habit" (buffer-string))))
                              (equal date "2026-12-14")))
                  (should (text-property-not-all (point-min) (point-max) 'org-habit-p nil))))
              (org-todo-list)
              (with-current-buffer org-agenda-buffer-name
                (should (string-match-p "Future habit" (buffer-string)))
                (should (string-match-p "Weekday habit" (buffer-string)))))))
      (when-let* ((buffer (get-file-buffer file)))
        (kill-buffer buffer))
      (delete-file file))))
