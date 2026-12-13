;; -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'org)
(require 'org-agenda)

(defgroup orgtick nil
  "Rank Org agenda tasks by their local WEIGHT property."
  :group 'org)

(defcustom orgtick-inbox-file nil
  "File for new tasks when no container is selected.
When nil, look for inbox.org among the agenda files."
  :type '(choice (const nil) file))

(defun orgtick--weight (&optional default)
  "Return local weight, DEFAULT or zero if missing, nil if malformed."
  (if-let* ((value (org-entry-get nil "WEIGHT" nil t)))
      (when (string-match-p "\\`[0-9]+\\'" value)
        (string-to-number value))
    (or default 0)))

(defun orgtick--checked-weight ()
  (let ((weight (orgtick--weight))
        (drawer (org-get-property-block))
        (case-fold-search t))
    (when (or (null weight)
              (and drawer
                   (or (> (count-matches "^[ \t]*:WEIGHT:" (car drawer) (cdr drawer)) 1)
                       (> (count-matches "^[ \t]*:WEIGHT[+]:" (car drawer) (cdr drawer)) 0))))
      (user-error "Invalid WEIGHT at %s:%d" buffer-file-name (line-number-at-pos)))
    weight))

(cl-defun orgtick-top (&key file headline tag)
  "Return the heaviest matching TODO as a plist, or nil if none match.
FILE is an agenda file stem or basename.  HEADLINE matches a title or
ancestor ignoring case.  TAG follows Org inheritance.  Ties keep agenda
file order, then document order.  All supplied filters must match."
  (let ((files (org-agenda-files t)) best)
    (when file
      (setq files (seq-filter (lambda (path)
                                (or (equal file (file-name-base path))
                                    (equal file (file-name-nondirectory path))))
                              files))
      (when (cdr files) (user-error "Ambiguous agenda file: %s" file)))
    (when files
      (org-map-entries
       (lambda ()
         (when (and (equal (org-get-todo-state) "TODO")
                    (or (not tag) (member (string-trim tag ":" ":") (org-get-tags)))
                    (or (not headline) (member-ignore-case headline (org-get-outline-path t))))
           (let ((weight (orgtick--checked-weight)))
             (when (> weight (or (plist-get best :weight) -1))
               (setq best (list :file (buffer-file-name) :line (line-number-at-pos)
                                :title (substring-no-properties (org-get-heading t t t t))
                                :weight weight))))))
       nil files))
    best))

(defun orgtick--label ()
  (when-let* ((weight (org-entry-get nil "WEIGHT" nil t)))
    (format "[%s] " weight)))

(defun orgtick-agenda-weight ()
  "Format the current entry's weight for `org-agenda-prefix-format'."
  (or (and (derived-mode-p 'org-mode) (orgtick--label)) ""))

(defun orgtick--fontify (start end)
  (save-match-data
    (save-excursion
      (goto-char start)
      (unless (org-before-first-heading-p) (org-back-to-heading t))
      (setq end (save-excursion (goto-char end) (line-end-position)))
      (remove-overlays (point) end 'orgtick t)
      (while (re-search-forward org-outline-regexp-bol end t)
        (when-let* ((label (orgtick--label))
                    (overlay (make-overlay (1- (point)) (point))))
          (overlay-put overlay 'orgtick t)
          (overlay-put overlay 'evaporate t)
          (overlay-put overlay 'after-string (propertize label 'face 'shadow)))))))

(defun orgtick-show-agenda-weights ()
  "Display weights next to headings in agenda files without editing them."
  (when (org-agenda-file-p)
    (jit-lock-register #'orgtick--fontify)))

(defun orgtick--record (container)
  (pcase-let ((`(,_ ,level ,state ,_ ,title ,tags) (org-heading-components)))
    (when (if container (null state) (equal state "TODO"))
      (let* ((weight (orgtick--weight))
             (face (nth (if org-cycle-level-faces
                            (mod (1- level) org-n-level-faces)
                          (1- (min level org-n-level-faces)))
                        org-level-faces))
             (label (concat (propertize (or title "") 'face face)
                            (when tags (propertize (concat " " tags) 'face 'org-tag))
                            (format "  [%s] " (or weight "?"))
                            (propertize (format "L%d  %s" (line-number-at-pos) (buffer-name))
                                        'face 'shadow))))
        (put-text-property 0 1 'orgtick-file (buffer-name) label)
        (list label (or weight 0) (point-marker) title)))))

(defun orgtick--group (candidate transform)
  (let ((file (get-text-property 0 'orgtick-file candidate)))
    (if transform (string-remove-suffix (concat "  " file) candidate) file)))

(defun orgtick--resolve-title (input records)
  (when (string-match-p "[\r\n]" input) (user-error "Expected a single headline"))
  (let* ((title (string-trim (substring-no-properties input)))
         (matches (seq-filter (lambda (r) (equal title (nth 3 r))) records)))
    (cond ((string-empty-p title) (user-error "Empty task name"))
          ((cdr matches) (user-error "Select a specific task named %s" title))
          (matches (nth 2 (car matches)))
          (t title))))

(defun orgtick--read (prompt &optional kind)
  (let* ((container (eq kind 'container))
         (create (eq kind 'create))
         (records (delq nil (org-map-entries (lambda () (orgtick--record container))
                                             nil 'agenda)))
         (sorted (sort records (lambda (a b) (> (cadr a) (cadr b)))))
         (table (lambda (string pred action)
                  (if (eq action 'metadata)
                      '(metadata (display-sort-function . identity)
                                 (cycle-sort-function . identity)
                                 (group-function . orgtick--group))
                    (complete-with-action action sorted string pred)))))
    (when (or sorted create)
      (let ((input (completing-read prompt table nil (not create))))
        (or (nth 2 (assoc input sorted))
            (and create (orgtick--resolve-title input sorted)))))))

(defun orgtick-find ()
  "Jump to a TODO heading, ranked by weight within each agenda file."
  (interactive)
  (org-goto-marker-or-bmk (or (orgtick--read "Task: ")
                              (user-error "No agenda task selected"))))

(defun orgtick--inbox ()
  (or orgtick-inbox-file
      (seq-find (lambda (file) (equal (file-name-nondirectory file) "inbox.org"))
                (org-agenda-files t))
      (user-error "No inbox.org in agenda; set orgtick-inbox-file")))

(defun orgtick--create (title parent)
  (let ((level (if parent (org-get-valid-level (org-outline-level) 1) 1))
        (state (or (car (member "TODO" org-not-done-keywords))
                   (car org-not-done-keywords) (user-error "No active TODO keyword"))))
    (if parent (org-end-of-subtree t t) (goto-char (point-max)))
    (unless (bolp) (insert "\n"))
    (insert (make-string level ?*) " " state " " title "\n")
    (forward-line -1)
    (org-entry-put nil "WEIGHT" "1")
    (point-marker)))

(defun orgtick-increase-or-create ()
  "Increment a TODO heading or enter a new name to create a task at 1.
Quit the container prompt to use the inbox.  Save previously clean files."
  (interactive)
  (let* ((task (orgtick--read "Increase or create task: " 'create))
         (new (stringp task))
         (target (if new
                     (condition-case nil (orgtick--read "Container: " 'container)
                       (quit nil))
                   task))
         (buffer (if target (marker-buffer target) (find-file-noselect (orgtick--inbox)))))
    (with-current-buffer buffer
      (unless (derived-mode-p 'org-mode) (user-error "Expected an Org file"))
      (org-with-wide-buffer
       (when target (goto-char target))
       (let ((save (not (buffer-modified-p))))
         (atomic-change-group
           (if new
               (setq task (orgtick--create task target))
             (let ((weight (or (orgtick--weight) (user-error "Invalid WEIGHT"))))
               (org-entry-put nil "WEIGHT" (number-to-string (1+ weight))))))
         (when save (save-buffer)))))
    (org-goto-marker-or-bmk task)))

(defun orgtick-set-weight (&optional weight)
  "Set WEIGHT on the current heading or the heading containing point."
  (interactive)
  (save-excursion
    (org-back-to-heading t)
    (let ((value (or weight (read-number "Weight: " (orgtick--weight 1)))))
      (unless (natnump value) (user-error "Weight must be a non-negative integer"))
      (org-entry-put nil "WEIGHT" (number-to-string value)))))

(defun orgtick-sort-siblings ()
  "Sort sibling subtrees by descending local WEIGHT, preserving ties."
  (interactive)
  (save-mark-and-excursion
    (org-back-to-heading t)
    (let ((mark-active nil) (transient-mark-mode t))
      (unless (org-up-heading-safe)
        (goto-char (point-min))
        (set-mark (point-max)))
      (org-sort-entries nil ?f (lambda () (or (orgtick--weight) 0)) #'>))))

(provide 'orgtick)
