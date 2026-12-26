;(setq doom-theme 'doom-one)
(load-theme 'catppuccin :no-confirm)
(setq catppuccin-flavor 'mocha)
(setq doom-font (font-spec :family "JetBrainsMonoNerdFont" :size 15))

(set-frame-parameter nil 'alpha-background 72) ; For current frame
(add-to-list 'default-frame-alist '(alpha-background . 100)) ; For all new frames henceforth

(setq ispell-dictionary "pt_BR")  ; Set default dictionary to pt-BR [web:2]
(setq ispell-hunspell-dict-paths-alist '(("pt_BR" "/usr/share/hunspell/pt_BR.dic")))  ; Adjust path if needed

(add-hook 'org-mode-hook 'turn-on-flyspell)  ; Enable inline spell check for Org files [web:8]

(map! :leader
      :desc "Comment line" "-" #'comment-line)

(map! :leader
      (:prefix ("t" . "toggle")
       ;; :desc "Toggle eshell split"            "e" #'+eshell/toggle
       :desc "Toggle line highlight in frame" "h" #'hl-line-mode
       :desc "Toggle line highlight globally" "H" #'global-hl-line-mode
       :desc "Toggle line numbers"            "l" #'doom/toggle-line-numbers
       :desc "Toggle markdown-view-mode"      "m" #'dt/toggle-markdown-view-mode
       :desc "Toggle truncate lines"          "t" #'toggle-truncate-lines
       :desc "Toggle treemacs"                "T" #'+treemacs/toggle
       :desc "Toggle vterm split"             "v" #'+vterm/toggle))

(setq display-line-numbers-type t)
(map! :leader
      (:prefix ("o" . "open here")
       :desc "Open eshell here"    "e" #'+eshell/here
       :desc "Open vterm here"     "v" #'+vterm/here))

;; Desloca o primeiro número em [BEG, END) por AMOUNT.
(defun my/evil-numbers--shift-first-in-range (amount beg end)
  "Shift the first number between BEG and END by AMOUNT.
Return non-nil when a number was shifted."
  (save-excursion
    (goto-char beg)
    (when (shift-number-increment-at-point-with-search
           :amount amount
           :range (cons beg end)
           :pad-default evil-numbers-pad-default
           :negative evil-numbers-negative
           :separator-chars evil-numbers-separator-chars
           :case evil-numbers-case
           :motion t)
      t)))

(defun my/evil-numbers--shift-selection (amount beg end type incremental)
  "Shift numbers in the active selection by AMOUNT, Neovim-style.
Only the first number on each selected line is changed.  When
INCREMENTAL is non-nil, each line that actually changes gets an
additional AMOUNT (1x, 2x, 3x...)."
  (let ((offset 0))
    (if (eq type 'block)
        (evil-apply-on-block
         (lambda (line-beg line-end)
           (when (my/evil-numbers--shift-first-in-range
                  (if incremental (* amount (1+ offset)) amount)
                  line-beg line-end)
             (when incremental (setq offset (1+ offset)))))
         beg end nil)
      (let* ((beg-marker (copy-marker beg))
             (end-marker (copy-marker end))
             (first-line (line-number-at-pos beg))
             (last-line (line-number-at-pos (max beg (1- end))))
             (line first-line))
        (unwind-protect
            (while (<= line last-line)
              (save-excursion
                (goto-char (point-min))
                (forward-line (1- line))
                (let* ((bol (line-beginning-position))
                       (eol (line-end-position))
                       (line-beg (if (or (eq type 'line) (/= line first-line))
                                     bol
                                   (max bol (marker-position beg-marker))))
                       (line-end (if (or (eq type 'line) (/= line last-line))
                                     eol
                                   (min eol (marker-position end-marker)))))
                  (when (and (< line-beg line-end)
                             (my/evil-numbers--shift-first-in-range
                              (if incremental (* amount (1+ offset)) amount)
                              line-beg line-end))
                    (when incremental (setq offset (1+ offset))))))
              (setq line (1+ line)))
          (set-marker beg-marker nil)
          (set-marker end-marker nil))))))

;; Operadores para o estado visual.
(evil-define-operator my/evil-numbers-inc-selection (amount beg end type)
  "Increment the first number on each selected line by AMOUNT."
  :motion nil (interactive "*<c><R>")
  (my/evil-numbers--shift-selection (or amount 1) beg end type nil))

(evil-define-operator my/evil-numbers-dec-selection (amount beg end type)
  "Decrement the first number on each selected line by AMOUNT."
  :motion nil (interactive "*<c><R>")
  (my/evil-numbers--shift-selection (- (or amount 1)) beg end type nil))

(evil-define-operator my/evil-numbers-inc-selection-incremental (amount beg end type)
  "Increment selected lines by AMOUNT, then 2*AMOUNT, 3*AMOUNT..."
  :motion nil (interactive "*<c><R>")
  (my/evil-numbers--shift-selection (or amount 1) beg end type t))

(evil-define-operator my/evil-numbers-dec-selection-incremental (amount beg end type)
  "Decrement selected lines by AMOUNT, then 2*AMOUNT, 3*AMOUNT..."
  :motion nil (interactive "*<c><R>")
  (my/evil-numbers--shift-selection (- (or amount 1)) beg end type t))

(after! evil-numbers
  ;; Normal: C-a/C-x como no Neovim (contagem e repetição com `.`).
  (evil-define-key 'normal 'global
    (kbd "C-a") #'evil-numbers/inc-at-pt
    (kbd "C-x") #'evil-numbers/dec-at-pt)

  ;; Visual: C-a/C-x e g C-a/g C-x (incremental) por linha.
  (evil-define-key 'visual 'global
    (kbd "C-a") #'my/evil-numbers-inc-selection
    (kbd "C-x") #'my/evil-numbers-dec-selection
    (kbd "g C-a") #'my/evil-numbers-inc-selection-incremental
    (kbd "g C-x") #'my/evil-numbers-dec-selection-incremental
    ;; Atalhos antigos do Doom no modo visual, agora funcionando.
    (kbd "g=") #'my/evil-numbers-inc-selection-incremental
    (kbd "g-") #'my/evil-numbers-dec-selection-incremental))

(custom-set-faces
 '(markdown-header-face ((t (:inherit font-lock-function-name-face :weight bold :family "variable-pitch"))))
 '(markdown-header-face-1 ((t (:inherit markdown-header-face :height 1.6))))
 '(markdown-header-face-2 ((t (:inherit markdown-header-face :height 1.5))))
 '(markdown-header-face-3 ((t (:inherit markdown-header-face :height 1.4))))
 '(markdown-header-face-4 ((t (:inherit markdown-header-face :height 1.3))))
 '(markdown-header-face-5 ((t (:inherit markdown-header-face :height 1.2))))
 '(markdown-header-face-6 ((t (:inherit markdown-header-face :height 1.1)))))

(defun dt/toggle-markdown-view-mode ()
  "Toggle between `markdown-mode' and `markdown-view-mode'."
  (interactive)
  (if (eq major-mode 'markdown-view-mode)
      (markdown-mode)
    (markdown-view-mode)))

(setq org-directory "~/Nextcloud/org/")
(setq org-modern-table-vertical 1)
(setq org-modern-table t)
(add-hook 'org-mode-hook #'hl-todo-mode)
;; Diretórios (e não uma lista fixa de arquivos): o Org expande cada
;; diretório na hora de abrir a agenda, então notas e dailies criadas
;; depois do Emacs ligar entram na agenda sem precisar reiniciar.
(setq org-agenda-files
      (list org-directory
            (expand-file-name "roam/" org-directory)
            (expand-file-name "roam/daily/" org-directory)))

;; Folding, block editing and other Org keys that are worth knowing:
;;   za / zo / zc / zR / zM  fold, open, close, open-all, close-all
;;   C-c '                   edit the current src/example block
;;   C-c C-x C-v             toggle link (image/PDF) previews
;;   SPC n e                 export menu
;;   SPC m t                 org-todo, SPC m q tags, SPC m o set property
;;   SPC n r ...             org-roam commands (see below)

(setq evil-respect-visual-line-mode nil) ; operações de linha usam a linha lógica

(defun my/org-visual-mode--preview-links-h (buf)
  "Preview links in BUF if it is still in visual mode."
  (when (buffer-live-p buf)
    (with-current-buffer buf
      (when my/org-visual-mode
        (ignore-errors (org-link-preview '(16)))))))

(define-minor-mode my/org-visual-mode
  "Rendered view for Org buffers.
When off, Org is shown raw: no prettification, no previews."
  :lighter " ✦"
  :global nil
  (if my/org-visual-mode
      (progn
        (when (fboundp 'org-modern-mode) (org-modern-mode 1))
        (when (fboundp 'org-appear-mode) (org-appear-mode 1))
        (org-indent-mode 1)
        (visual-line-mode 1)
        (setq-local org-hide-emphasis-markers t)
        (setq-local org-pretty-entities t)
        (when (fboundp 'org-link-preview)
          ;; Defer so opening a big file stays fast.
          (run-with-idle-timer 0.3 nil
                               #'my/org-visual-mode--preview-links-h
                               (current-buffer)))
        (if (bound-and-true-p my/org-typst-math-mode)
            (progn
              (when (fboundp 'org-fragtog-mode) (org-fragtog-mode -1))
              (ignore-errors (my/org-typst-math-refresh)))
          (when (fboundp 'org-fragtog-mode) (org-fragtog-mode 1))))
    (when (fboundp 'org-fragtog-mode) (org-fragtog-mode -1))
    (when (fboundp 'my/org-typst-math-clear) (my/org-typst-math-clear))
    (when (fboundp 'org-link-preview) (ignore-errors (org-link-preview '(64))))
    (ignore-errors (org-clear-latex-preview (point-min) (point-max)))
    (when (fboundp 'org-modern-mode) (org-modern-mode -1))
    (when (fboundp 'org-appear-mode) (org-appear-mode -1))
    (org-indent-mode -1)
    (visual-line-mode -1)
    (setq-local org-hide-emphasis-markers nil)
    (setq-local org-pretty-entities nil)))

(defun my/org-visual-mode-enable-h ()
  "Turn on `my/org-visual-mode' in new Org buffers."
  (unless my/org-visual-mode
    (my/org-visual-mode 1)))

(add-hook 'org-mode-hook #'my/org-visual-mode-enable-h)

(after! evil-snipe
  (evil-snipe-override-mode 1)
  (evil-snipe-mode -1))

(defun my/disable-evil-snipe-h ()
  "Keep evil-snipe off so `s'/`S' stay as Vim's substitute."
  (when (bound-and-true-p evil-snipe-mode)
    (evil-snipe-mode -1)))

(add-hook 'doom-first-input-hook #'my/disable-evil-snipe-h 100)

;; `$' no Org: fim da linha lógica, mesmo com `visual-line-mode'.
(defun my/org-end-of-line-logical (&optional n)
  "Go to the true end of the logical line, ignoring visual wrapping."
  (interactive "p")
  (let ((visual-line-mode nil))
    (evil-org-end-of-line n)))

(defun my/org-beginning-of-line-logical (&optional n)
  "Go to the true beginning of the logical line, ignoring visual wrapping."
  (interactive "p")
  (let ((visual-line-mode nil)
        (evil-respect-visual-line-mode nil))
    (evil-org-beginning-of-line n)))

(defun my/org-insert-line-logical (count)
  "Insert at the start of the logical Org line, ignoring wrapping for COUNT."
  (interactive "p")
  (let ((visual-line-mode nil)
        (evil-respect-visual-line-mode nil))
    (evil-org-insert-line count)))

(defun my/org-append-line-logical (count)
  "Append at the end of the logical Org line, ignoring wrapping for COUNT."
  (interactive "p")
  (let ((visual-line-mode nil)
        (evil-respect-visual-line-mode nil))
    (evil-org-append-line count)))

;; Alternativas explícitas para operar na linha de tela atual.
(defun my/org-append-visual-line (count)
  "Append at the end of the current visual line, ignoring wrapping for COUNT."
  (interactive "p")
  (let ((evil-respect-visual-line-mode t))
    (evil-append-line count)))

(defun my/org-insert-visual-line (count)
  "Insert at the start of the current visual line, ignoring wrapping for COUNT."
  (interactive "p")
  (let ((evil-respect-visual-line-mode t))
    (evil-insert-line count)))

(defun my/org-change-visual-line ()
  "Change to the end of the current visual line."
  (interactive)
  (let ((evil-respect-visual-line-mode t))
    (call-interactively #'evil-change-line)))

(defun my/org-delete-visual-line-to-eol ()
  "Delete to the end of the current visual line."
  (interactive)
  (let ((evil-respect-visual-line-mode t))
    (call-interactively #'evil-delete-line)))

(after! evil-org
  ;; gj/gk = linha de tela (j/k continuam sendo linha lógica).
  (evil-define-key '(normal visual motion) 'evil-org-mode
    (kbd "gj") #'evil-next-visual-line
    (kbd "gk") #'evil-previous-visual-line
    (kbd "0")  #'my/org-beginning-of-line-logical
    (kbd "$")  #'my/org-end-of-line-logical
    (kbd "g0") #'evil-beginning-of-visual-line
    (kbd "g$") #'evil-end-of-visual-line)

  ;; A/I no Org (headings, listas e texto) usam a linha lógica inteira.
  (evil-define-key 'normal 'evil-org-mode
    (kbd "A") #'my/org-append-line-logical
    (kbd "I") #'my/org-insert-line-logical)

  ;; Operações explícitas na linha de tela atual.
  (evil-define-key 'normal 'evil-org-mode
    (kbd "gA") #'my/org-append-visual-line
    (kbd "gI") #'my/org-insert-visual-line
    (kbd "gC") #'my/org-change-visual-line
    (kbd "gD") #'my/org-delete-visual-line-to-eol)

  ;; Em Org, `ip'/`ap' usam o elemento Org, não a noção de parágrafo
  ;; do Emacs (que engole headings e listas sem linha em branco).
  (evil-define-key '(visual operator) 'evil-org-mode
    "ip" #'evil-org-inner-object
    "ap" #'evil-org-an-object))

(after! org-roam
  (setq org-roam-directory (expand-file-name "roam/" org-directory)
        org-roam-link-type "roam"
        org-roam-link-auto-replace t
        org-roam-extract-new-file-path "%<%Y%m%d%H%M%S>_${slug}.org"
        org-roam-capture-templates
        '(("A" "Referência externa" plain
           "* Conteúdo\n%?\n\n* Referência\n"
           :target (file+head "%<%Y%m%d%H%M%S>_${slug}.org"
                              "#+title: ${title}\n")
           :unnarrowed t)
          ("B" "Nota" plain
           "* Conteúdo\n%?\n\n* Referências\n"
           :target (file+head "%<%Y%m%d%H%M%S>_${slug}.org"
                              "#+title: ${title}\n")
           :unnarrowed t)
          ("D" "Dúvida" plain
           "* Conteúdo\n%?\n\n* Referências\n"
           :target (file+head "%<%Y%m%d%H%M%S>_${slug}.org"
                              "#+title: ${title}\n")
           :unnarrowed t)
          ("N" "Node simples" plain
           "%?"
           :target (file+head "%<%Y%m%d%H%M%S>_${slug}.org"
                              "#+title: ${title}\n")
           :unnarrowed t))))

(defun my/org-roam-capture-template (key)
  "Capture a new Org-roam note using template KEY."
  (org-roam-capture nil key))

(after! org-roam-graph
  ;; `dot' (graphviz) já está instalado; o grafo é gerado como SVG.
  ;; Sem isto, `org-roam-graph-viewer' fica nil (sem Firefox) e o comando
  ;; quebra com "wrong-type-argument". Abrimos no navegador padrão.
  (setq org-roam-graph-viewer #'browse-url))

(map! :leader
      (:prefix ("n r" . "roam")
       :desc "Nova nota (referência externa)" "A"
       (cmd! (my/org-roam-capture-template "A"))
       :desc "Nova nota" "B"
       (cmd! (my/org-roam-capture-template "B"))
       :desc "Nova dúvida" "D"
       (cmd! (my/org-roam-capture-template "D"))
       :desc "Node simples" "N"
       (cmd! (my/org-roam-capture-template "N"))
       :desc "Toggle visual/edit" "v" #'my/org-visual-mode
       :desc "Grafo interativo (org-roam-ui)" "g" #'org-roam-ui-open
       :desc "Grafo local da nota" "G" #'my/org-roam-ui-local-graph))

(map! :map org-mode-map
      "C-c e" #'my/org-visual-mode)

;;; Imagens e anexos: assets/<nota>/ com links file: relativos
(defun my/org--note-assets-dir ()
  "Return the per-note asset directory, or nil outside a visited file."
  (when buffer-file-name
    (expand-file-name (concat "assets/" (file-name-base buffer-file-name))
                      (file-name-directory buffer-file-name))))

(add-hook 'org-mode-hook
          (defun my/org-setup-assets-h ()
            (when-let* ((dir (my/org--note-assets-dir)))
              (setq-local org-download-image-dir dir))))

(after! org-download
  (setq org-download-method 'directory
        org-download-heading-lvl nil
        org-download-link-format "[[file:%s]]\n"
        org-download-annotate-function (lambda (_link) "")
        org-download-abbreviate-filename-function #'file-relative-name
        org-download-screenshot-method "grim -g \"$(slurp)\" %s"
        org-download-timestamp "_%Y%m%d_%H%M%S"))

(defun my/org-insert-image-file (file)
  "Copy image FILE into this note's assets dir and insert a relative link."
  (interactive
   (list (read-file-name
          "Image: " nil nil t nil
          (lambda (f)
            (or (file-directory-p f)
                (string-match-p (image-file-name-regexp) f))))))
  (unless (my/org--note-assets-dir)
    (user-error "Save the note first so it has an assets directory"))
  (let* ((dir (my/org--note-assets-dir))
         (dest (expand-file-name (file-name-nondirectory file) dir)))
    (make-directory dir t)
    (unless (equal (expand-file-name file) dest)
      (copy-file file dest 1))
    (insert (format "[[file:%s]]\n"
                    (file-relative-name
                     dest (file-name-directory buffer-file-name))))))

(defun my/org-insert-image-screenshot ()
  "Screenshot a screen region into assets/ and insert a relative link."
  (interactive)
  (unless (my/org--note-assets-dir)
    (user-error "Save the note first so it has an assets directory"))
  (org-download-screenshot))

(map! :map org-mode-map
      "C-c I" #'my/org-insert-image-file
      "C-c s" #'my/org-insert-image-screenshot)

;;; Imagens do clipboard (Wayland: wl-paste; X11: xclip)
(setq org-image-align 'center)

(defun my/org--clipboard-image-backend ()
  "Return the clipboard backend to use, or nil when unavailable.
Prefer `wl-paste' on Wayland, falling back to `xclip' on X11."
  (cond
   ((and (or (getenv "WAYLAND_DISPLAY")
             (equal (getenv "XDG_SESSION_TYPE") "wayland"))
         (executable-find "wl-paste"))
    'wl-paste)
   ((and (getenv "DISPLAY")
         (executable-find "xclip"))
    'xclip)))

(defun my/org--clipboard-image-types (backend)
  "Return clipboard MIME types available through BACKEND."
  (ignore-errors
    (mapcar #'string-trim
            (pcase backend
              ('wl-paste (process-lines "wl-paste" "--list-types"))
              ('xclip (process-lines "xclip" "-selection" "clipboard"
                                     "-t" "TARGETS" "-o"))))))

(defun my/org--clipboard-image-mime (types)
  "Pick an image MIME type from TYPES, or nil if there is none."
  (catch 'found
    (dolist (mime '("image/png" "image/jpeg" "image/gif"
                    "image/webp" "image/bmp"))
      (when (member mime types)
        (throw 'found mime)))
    (dolist (type types)
      (when (string-prefix-p "image/" type)
        (throw 'found type)))))

(defun my/org--clipboard-image-extract (backend mime)
  "Save clipboard image of MIME using BACKEND to a temp file.
Return (FILE . IMAGE-TYPE).  Signal `user-error' on failure."
  (let ((tmp (make-temp-file "org-clipboard-" nil ".img"))
        success)
    (unwind-protect
        (progn
          (let ((status
                 (pcase backend
                   ('wl-paste
                    (call-process "wl-paste" nil (list :file tmp) nil
                                  "--no-newline" "--type" mime))
                   ('xclip
                    (call-process "xclip" nil (list :file tmp) nil
                                  "-selection" "clipboard"
                                  "-t" mime "-o")))))
            (unless (and (eql status 0)
                         (file-exists-p tmp)
                         (> (file-attribute-size (file-attributes tmp)) 0))
              (user-error "Não foi possível ler a imagem do clipboard"))
            (let ((type (ignore-errors (image-type-from-file-header tmp))))
              (unless type
                (user-error "O clipboard não contém uma imagem válida"))
              (setq success t)
              (cons tmp type))))
      (unless success
        (ignore-errors (delete-file tmp))))))

(defun my/org--image-type-extension (type)
  "Return a file extension for image TYPE."
  (pcase type
    ('jpeg "jpg")
    ('png "png")
    ('gif "gif")
    ('webp "webp")
    ('bmp "bmp")
    ('svg "svg")
    ('tiff "tiff")
    (_ "png")))

(defun my/org--clipboard-image-dest (ext)
  "Return a unique path in images/ beside the current Org file.
EXT is the image file extension."
  (unless buffer-file-name
    (user-error "Salve o arquivo Org antes de colar imagens"))
  (let* ((dir (expand-file-name "images"
                                (file-name-directory buffer-file-name)))
         (_ (make-directory dir t))
         (base (expand-file-name
                (format-time-string "clipboard-%Y%m%d-%H%M%S")
                dir))
         (candidate (concat base "." ext))
         (i 1))
    (while (file-exists-p candidate)
      (setq candidate (format "%s-%d.%s" base i ext)
            i (1+ i)))
    candidate))

(defun my/org--preview-image-link (beg end)
  "Preview the image link between BEG and END."
  (cond
   ((fboundp 'org-link-preview-region)
    (org-link-preview-region nil nil beg end))
   ((fboundp 'org-display-inline-images)
    (org-display-inline-images nil nil beg end))))

(defun my/org-paste-image-from-clipboard ()
  "Paste an image from the clipboard into images/ and insert its link.
Uses `wl-paste' on Wayland or `xclip' on X11."
  (interactive)
  (unless buffer-file-name
    (user-error "Salve o arquivo Org antes de colar imagens"))
  (let* ((backend (my/org--clipboard-image-backend))
         (mime (and backend
                    (my/org--clipboard-image-mime
                     (my/org--clipboard-image-types backend)))))
    (unless backend
      (user-error "Instale `wl-paste' (Wayland) ou `xclip' (X11)"))
    (unless mime
      (user-error "O clipboard não contém uma imagem válida"))
    (let* ((extracted (my/org--clipboard-image-extract backend mime))
           (tmp (car extracted))
           (ext (my/org--image-type-extension (cdr extracted))))
      (unwind-protect
          (let ((dest (my/org--clipboard-image-dest ext)))
            (copy-file tmp dest nil)
            (let ((beg (point)))
              (insert (format "[[file:%s]]\n"
                              (file-relative-name
                               dest (file-name-directory buffer-file-name))))
              (my/org--preview-image-link beg (point))))
        (ignore-errors (delete-file tmp))))))

(map! :map org-mode-map
      "C-c i" #'my/org-paste-image-from-clipboard)

(use-package! websocket
  :after org-roam)

(defun my/graph-color (face attribute fallback)
  "Return FACE's ATTRIBUTE as a color string, or FALLBACK."
  (let ((value (and (facep face) (face-attribute face attribute nil t))))
    (if (stringp value) value fallback)))

(defun my/org-roam-ui-theme ()
  "Build `org-roam-ui-custom-theme' from the current faces.
O `org-roam-ui' tem um bug no caminho que lê `hl-line-face'; gerar o
tema aqui evita esse caminho e casa as cores com o tema atual."
  (let ((bg (face-background 'default nil t))
        (fg (face-foreground 'default nil t)))
    `((bg . ,(or (my/graph-color 'hl-line :background nil) bg))
      (bg-alt . ,bg)
      (fg . ,fg)
      (fg-alt . ,(or (my/graph-color 'font-lock-comment-face :foreground nil) fg))
      (red . ,(or (my/graph-color 'error :foreground nil) "#ff5555"))
      (orange . ,(or (my/graph-color 'warning :foreground nil) "#f1fa8c"))
      (yellow . ,(or (my/graph-color 'font-lock-builtin-face :foreground nil) "#ffb86c"))
      (green . ,(or (my/graph-color 'success :foreground nil) "#50fa7b"))
      (cyan . ,(or (my/graph-color 'font-lock-constant-face :foreground nil) "#8be9fd"))
      (blue . ,(or (my/graph-color 'font-lock-keyword-face :foreground nil) "#ff79c6"))
      (violet . ,(or (my/graph-color 'font-lock-constant-face :foreground nil) "#8be9fd"))
      (magenta . ,(or (my/graph-color 'font-lock-preprocessor-face :foreground nil) "#bd93f9")))))

(defun my/org-roam-ui-local-graph ()
  "Show the local graph of the node at point.
Starts the server and opens the browser first, if necessary."
  (interactive)
  (require 'org-roam)
  (require 'org-roam-ui)
  (unless org-roam-ui-ws-socket
    ;; The page has to load and open its websocket before we can send
    ;; the `local' command to it. Wait a bit, but never hang.
    (org-roam-ui-open)
    (let ((deadline (+ (float-time) 3.0)))
      (while (and (null org-roam-ui-ws-socket)
                  (< (float-time) deadline))
        (sleep-for 0.05))))
  (if org-roam-ui-ws-socket
      (org-roam-ui-node-local)
    (message "org-roam-ui: o navegador ainda não conectou; tente de novo.")))

(use-package! org-roam-ui
  :after org-roam
  :config
  (setq org-roam-ui-sync-theme nil      ; usamos o tema calculado abaixo
        org-roam-ui-custom-theme (my/org-roam-ui-theme)
        org-roam-ui-follow t            ; grafo acompanha a nota aberta
        org-roam-ui-update-on-save t    ; atualiza o grafo ao salvar
        org-roam-ui-open-on-start nil)  ; não abre 2 abas: quem abre é o comando
  (add-hook 'doom-load-theme-hook
            (lambda () (setq org-roam-ui-custom-theme (my/org-roam-ui-theme)))))

(custom-theme-set-faces!
'doom-one
'(org-level-1 :inherit outline-1 :height 1.6)
'(org-level-2 :inherit outline-2 :height 1.5)
'(org-level-3 :inherit outline-3 :height 1.4)
'(org-level-4 :inherit outline-3 :height 1.3)
'(org-level-6 :inherit outline-3 :height 1.1)
'(org-level-5 :inherit outline-3 :height 1.2)
'(org-level-7 :inherit outline-3 :height 1.0)
'(org-level-8 :inherit outline-3 :height 1.0)
'(org-document-title  :height 1.8 :bold t :underline nil))

(use-package! laas
  :hook ((org-mode latex-mode) . laas-mode)
  :config
  (setq laas-enable-auto-space t))

(use-package! org-fragtog
  :commands org-fragtog-mode)

(defvar my/org-typst-math-cache-dir
  (expand-file-name "typst-math/" doom-cache-dir))

(defvar-local my/org-typst-math--overlays nil)

(defun my/org-typst-math--strip (raw)
  "Strip math delimiters from RAW fragment."
  (let ((s (string-trim raw)))
    (cond
     ((string-prefix-p "$$" s) (substring s 2 -2))
     ((string-prefix-p "$" s) (substring s 1 -1))
     ((string-prefix-p "\\(" s) (substring s 2 -2))
     ((string-prefix-p "\\[" s) (substring s 2 -2))
     (t s))))

(defun my/org-typst-math--fragments ()
  "Return (BEG END CONTENT) for each LaTeX fragment in the buffer."
  (let (result)
    (org-element-map (org-element-parse-buffer) 'latex-fragment
      (lambda (el)
        (let* ((beg (org-element-property :begin el))
               (end (org-element-property :end el))
               (content (my/org-typst-math--strip
                         (or (org-element-property :value el) ""))))
          (unless (string-empty-p (string-trim content))
            (push (list beg end content) result)))))
    (nreverse result)))

(defun my/org-typst-math--render (content)
  "Compile CONTENT as Typst math and return a cached PNG path, or nil."
  (when (executable-find "typst")
    (let* ((bg (or (face-attribute 'default :background) "#ffffff"))
           (fg (or (face-attribute 'default :foreground) "#000000"))
           (key (sha1 (concat content "\0" bg fg)))
           (png (expand-file-name (concat key ".png")
                                  my/org-typst-math-cache-dir)))
      (unless (file-exists-p png)
        (make-directory my/org-typst-math-cache-dir t)
        (let* ((dir (make-temp-file "org-typst-" t))
               (typ (expand-file-name "main.typ" dir))
               (out (expand-file-name "out.png" dir)))
          (unwind-protect
              (progn
                (with-temp-file typ
                  (insert (format "#set page(width: auto, height: auto, margin: 0.35em, fill: rgb(\"%s\"))\n#set text(size: 12pt, fill: rgb(\"%s\"))\n$%s$\n"
                                  bg fg content)))
                (when (eq 0 (call-process
                             "typst" nil nil nil
                             "compile" "--format" "png" "--ppi" "300"
                             "--root" dir typ out))
                  (rename-file out png t)))
            (ignore-errors (delete-directory dir t)))))
      (and (file-exists-p png) png))))

(defun my/org-typst-math-clear ()
  "Remove all Typst math overlays from the current buffer."
  (interactive)
  (mapc #'delete-overlay my/org-typst-math--overlays)
  (setq my/org-typst-math--overlays nil))

(defun my/org-typst-math-refresh ()
  "Render all Typst math fragments in the current buffer."
  (interactive)
  (my/org-typst-math-clear)
  (when (and my/org-typst-math-mode (display-graphic-p))
    (dolist (frag (my/org-typst-math--fragments))
      (pcase-let ((`(,beg ,end ,content) frag))
        (when-let* ((png (my/org-typst-math--render content))
                    (img (ignore-errors (create-image png 'png nil))))
          (let ((ov (make-overlay beg end)))
            (overlay-put ov 'display img)
            (overlay-put ov 'face 'default)
            (overlay-put ov 'my/org-typst-math t)
            (push ov my/org-typst-math--overlays)))))))

(defun my/org-typst-math-refresh-h ()
  "Refresh Typst previews after saving, when enabled."
  (when (and my/org-typst-math-mode my/org-visual-mode)
    (ignore-errors (my/org-typst-math-refresh))))

(define-minor-mode my/org-typst-math-mode
  "Render Typst math fragments in this Org buffer.
Enable it per file with a `#+typst-math: t' keyword."
  :lighter " typst"
  :global nil
  (if my/org-typst-math-mode
      (progn
        ;; LaTeX snippets would insert the wrong syntax here.
        (when (bound-and-true-p laas-mode) (laas-mode -1))
        (when (fboundp 'org-fragtog-mode) (org-fragtog-mode -1))
        (add-hook 'after-save-hook #'my/org-typst-math-refresh-h nil t)
        (when my/org-visual-mode (ignore-errors (my/org-typst-math-refresh))))
    (remove-hook 'after-save-hook #'my/org-typst-math-refresh-h t)
    (my/org-typst-math-clear)))

(defun my/org-typst-math-auto-enable-h ()
  "Enable `my/org-typst-math-mode' when the file opts in."
  (when (save-excursion
          (goto-char (point-min))
          (let ((case-fold-search t))
            (re-search-forward "^#\\+\\(?:typst[-_]math\\): *t" nil t)))
    (my/org-typst-math-mode 1)))

(add-hook 'org-mode-hook #'my/org-typst-math-auto-enable-h)

(map! :map org-mode-map
      :localleader
      (:prefix ("m" . "math")
       :desc "Typst preview buffer" "t" #'my/org-typst-math-refresh
       :desc "Clear Typst previews" "T" #'my/org-typst-math-clear))

(use-package! ox-typst
  :after ox)

(use-package! typst-ts-mode
  :mode ("\\.typ\\'" . typst-ts-mode)
  :config
  (add-hook 'typst-ts-mode-hook #'eglot-ensure))

(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs '((typst-ts-mode) . ("tinymist"))))

;; `treesit-language-source-alist' só existe depois que `treesit' carrega;
;; sem o `with-eval-after-load' isto aborta o carregamento do config.
(with-eval-after-load 'treesit
  (add-to-list 'treesit-language-source-alist
               '(typst "https://github.com/uben0/tree-sitter-typst")))

(defvar my/org-pdf-preview-dir
  (expand-file-name "pdf-previews/" doom-cache-dir))

(defun my/org-preview-pdf-file-fn (ov path _link)
  "Preview the first page of PDF at PATH in overlay OV."
  (when (and (display-graphic-p)
             (string-match-p "\\.pdf\\'" path)
             (executable-find "pdftoppm"))
    (let* ((pdf (expand-file-name path))
           (cache (expand-file-name (concat (sha1 pdf) ".png")
                                    my/org-pdf-preview-dir)))
      (unless (file-exists-p cache)
        (make-directory my/org-pdf-preview-dir t)
        (call-process "pdftoppm" nil nil nil
                      "-png" "-r" "80" "-f" "1" "-singlefile"
                      pdf (file-name-sans-extension cache)))
      (when (file-exists-p cache)
        (let ((img (ignore-errors
                     (create-image cache 'png nil :max-width 600))))
          (when img
            (overlay-put ov 'display img)
            (overlay-put ov 'face 'default)
            t))))))

(defun my/org-preview-file-fn (ov path link)
  "Preview file links, rendering PDFs as page thumbnails."
  (if (string-match-p "\\.pdf\\'" path)
      (my/org-preview-pdf-file-fn ov path link)
    (org-link-preview-file ov path link)))

(after! org
  ;; Doom references a helper that does not exist in this version; use the
  ;; working one so attachment previews actually render.
  (org-link-set-parameters "attachment" :preview #'+org-link-preview-attachment-fn)
  (org-link-set-parameters "download" :preview #'+org-link-preview-attachment-fn)
  (org-link-set-parameters "file" :preview #'my/org-preview-file-fn))

(after! consult
  (setq consult-preview-key '("C-SPC" :debounce 0.4 any)))

(defvar my/pdf-keys-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "j") #'pdf-view-next-line-or-next-page)
    (define-key map (kbd "k") #'pdf-view-previous-line-or-previous-page)
    (define-key map (kbd "J") #'pdf-view-next-page)
    (define-key map (kbd "K") #'pdf-view-previous-page)
    (define-key map (kbd "gg") #'pdf-view-first-page)
    (define-key map (kbd "G") #'pdf-view-last-page)
    (define-key map (kbd "r") #'pdf-view-revert-buffer)
    (define-key map (kbd "R") #'pdf-view-rotate-clockwise)
    (define-key map (kbd "/") #'isearch-forward)
    (define-key map (kbd "n") #'isearch-repeat-forward)
    (define-key map (kbd "N") #'isearch-repeat-backward)
    (define-key map (kbd "+") #'pdf-view-enlarge)
    (define-key map (kbd "-") #'pdf-view-shrink)
    (define-key map (kbd "0") #'pdf-view-fit-page-to-window)
    (define-key map (kbd "f") #'pdf-links-action-perform)
    (define-key map (kbd "F") #'pdf-links-action-perform)
    (define-key map (kbd "g") #'pdf-view-goto-page)
    (define-key map (kbd "TAB") #'pdf-outline)
    (define-key map (kbd "q") #'kill-current-buffer)
    map)
  "Teclas estilo Zathura para `pdf-view-mode'.")

(defun my/pdf-view-keys-h ()
  "Make `my/pdf-keys-map' the highest-priority keys in PDF buffers."
  (setq-local emulation-mode-map-alists
              (cons (list (cons t my/pdf-keys-map))
                    emulation-mode-map-alists)))

(add-hook 'pdf-view-mode-hook #'my/pdf-view-keys-h)

(defun my/zoxide-dir ()
  "Choose a directory from zoxide's database."
  (interactive)
  (let ((dirs (ignore-errors (process-lines "zoxide" "query" "-l"))))
    (unless dirs (user-error "zoxide database is empty"))
    (if (fboundp 'consult--read)
        (consult--read dirs :prompt "Zoxide: " :sort nil :require-match t)
      (completing-read "Zoxide: " dirs nil t))))

(defun my/zoxide-dirvish ()
  "Open Dirvish in a directory chosen with zoxide."
  (interactive)
  (dirvish (file-name-as-directory (my/zoxide-dir))))

(defun my/zoxide-find-file ()
  "Choose a zoxide directory, then a file in it with `consult-fd'."
  (interactive)
  (consult-fd (file-name-as-directory (my/zoxide-dir))))

(defvar my/dirvish-keys-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "j") #'dired-next-line)
    (define-key map (kbd "k") #'dired-previous-line)
    (define-key map (kbd "h") #'dired-up-directory)
    (define-key map (kbd "l") #'dired-find-file)
    (define-key map (kbd "RET") #'dired-find-file)
    (define-key map (kbd "SPC") #'dired-toggle-marks)
    (define-key map (kbd "y") #'dirvish-yank-menu)
    (define-key map (kbd "p") #'dirvish-yank)
    (define-key map (kbd "d") #'dired-do-delete)
    (define-key map (kbd "a") #'dired-create-empty-file)
    (define-key map (kbd "r") #'dired-do-rename)
    (define-key map (kbd "f") #'dirvish-fd)
    (define-key map (kbd "Z") #'my/zoxide-dirvish)
    (define-key map (kbd "z") #'my/zoxide-dirvish)
    (define-key map (kbd "/") #'dired-isearch-filenames)
    (define-key map (kbd ".") #'dired-omit-mode)
    (define-key map (kbd "gg") #'beginning-of-buffer)
    (define-key map (kbd "G") #'end-of-buffer)
    (define-key map (kbd "q") #'dirvish-quit)
    map)
  "Teclas estilo Yazi para buffers do Dirvish.")

(defun my/dirvish-keys-h ()
  "Make `my/dirvish-keys-map' win over Dired/Dirvish defaults."
  (setq-local emulation-mode-map-alists
              (cons (list (cons t my/dirvish-keys-map))
                    emulation-mode-map-alists)))

(after! dirvish
  (setq dirvish-attributes
        '(nerd-icons subtree-state collapse git-msg file-time file-size)
        dirvish-preview-dispatchers
        '(image gif video audio epub archive pdf)
        dirvish-path-separators '("  ⌂" "  ∀" " ⋗ "))
  (add-hook 'dired-mode-hook #'my/dirvish-keys-h))

(map! :leader
      :desc "Zoxide → Dirvish" "f z" #'my/zoxide-dirvish
      :desc "Zoxide → arquivo" "f Z" #'my/zoxide-find-file
      :desc "Buscar arquivos (fd)" "s F" #'consult-fd)

(setq display-line-numbers-type t)   ;; Turn line numbers on
(setq confirm-kill-emacs nil)        ;; Don't confirm on exit
