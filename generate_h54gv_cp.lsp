;; ============================================================================
;; PROGRAM : generate_h54gv_cp.lsp
;; AUTHOR  : Antigravity CAD Engine
;; ENCODING: ANSI (CP949)
;; LAST MODIFIED: 2026-11-27 11:55:00
;;
;; [VERSION HISTORY & ROLLBACK LOG]
;;   v1.0 (2026-11-27 11:55:00) - Initial release: Updates H54GV 150x50 posts to
;;        100x50 + 50x50 (width 150 match) and generates Dooshin-style CP &
;;        single-part shop drawing (Danpoom) sheet NO.1.
;; ============================================================================

(vl-load-com)

(defun _h54-ensure-layer (name col ltype / )
  (if (not (tblsearch "LAYER" name))
    (entmakex
      (list
        '(0 . "LAYER")
        '(100 . "AcDbSymbolTableRecord")
        '(100 . "AcDbLayerTableRecord")
        (cons 2 name)
        '(70 . 0)
        (cons 62 col)
        (cons 6 (if ltype ltype "CONTINUOUS"))
      )
    )
  )
)

(defun _h54-text (x y h txt lay col / )
  (entmakex
    (list
      '(0 . "TEXT")
      '(100 . "AcDbEntity")
      (cons 8 lay)
      (cons 62 col)
      '(100 . "AcDbText")
      (cons 10 (list x y 0.0))
      (cons 40 h)
      (cons 1 txt)
      '(41 . 0.8)
      '(7 . "Standard")
    )
  )
)

(defun _h54-line (x1 y1 x2 y2 lay col / )
  (entmakex
    (list
      '(0 . "LINE")
      '(100 . "AcDbEntity")
      (cons 8 lay)
      (cons 62 col)
      '(100 . "AcDbLine")
      (cons 10 (list x1 y1 0.0))
      (cons 11 (list x2 y2 0.0))
    )
  )
)

(defun _h54-rect (x y w h lay col / )
  (entmakex
    (list
      '(0 . "LWPOLYLINE")
      '(100 . "AcDbEntity")
      (cons 8 lay)
      (cons 62 col)
      '(100 . "AcDbPolyline")
      '(90 . 4)
      '(70 . 1)
      (cons 10 (list x y))
      (cons 10 (list (+ x w) y))
      (cons 10 (list (+ x w) (+ y h)))
      (cons 10 (list x (+ y h)))
    )
  )
)

(defun _h54-tri (x1 y1 x2 y2 x3 y3 lay col / )
  (entmakex
    (list
      '(0 . "LWPOLYLINE")
      '(100 . "AcDbEntity")
      (cons 8 lay)
      (cons 62 col)
      '(100 . "AcDbPolyline")
      '(90 . 3)
      '(70 . 1)
      (cons 10 (list x1 y1))
      (cons 10 (list x2 y2))
      (cons 10 (list x3 y3))
    )
  )
)

(defun _h54-circle (cx cy r lay col / )
  (entmakex
    (list
      '(0 . "CIRCLE")
      '(100 . "AcDbEntity")
      (cons 8 lay)
      (cons 62 col)
      '(100 . "AcDbCircle")
      (cons 10 (list cx cy 0.0))
      (cons 40 r)
    )
  )
)

(defun _h54-lug-outline (x y w h rTop lay col / xR yArc)
  (setq xR (+ x w))
  (setq yArc (+ y (- h rTop)))
  (entmakex
    (list
      '(0 . "LWPOLYLINE")
      '(100 . "AcDbEntity")
      (cons 8 lay)
      (cons 62 col)
      '(100 . "AcDbPolyline")
      '(90 . 4)
      '(70 . 1)
      (cons 10 (list x y))
      (cons 10 (list xR y))
      (cons 10 (list xR yArc))
      (cons 42 1.0)
      (cons 10 (list x yArc))
    )
  )
)

(defun _h54-dim-lin (p1 p2 ptLoc rotDeg lay / )
  (entmakex
    (list
      '(0 . "DIMENSION")
      '(100 . "AcDbEntity")
      (cons 8 lay)
      '(62 . 1)
      '(100 . "AcDbDimension")
      (cons 10 (list (car ptLoc) (cadr ptLoc) 0.0))
      '(70 . 32)
      '(1 . "")
      '(3 . "Standard")
      '(100 . "AcDbAlignedDimension")
      (cons 13 (list (car p1) (cadr p1) 0.0))
      (cons 14 (list (car p2) (cadr p2) 0.0))
      (cons 50 (* rotDeg (/ pi 180.0)))
      '(100 . "AcDbRotatedDimension")
    )
  )
)

(defun _h54-dim-dia (cx cy r angDeg txt lay / rad p1 p2)
  (setq rad (* angDeg (/ pi 180.0)))
  (setq p1 (list (+ cx (* r (cos rad))) (+ cy (* r (sin rad))) 0.0))
  (setq p2 (list (- cx (* r (cos rad))) (- cy (* r (sin rad))) 0.0))
  (entmakex
    (list
      '(0 . "DIMENSION")
      '(100 . "AcDbEntity")
      (cons 8 lay)
      '(62 . 1)
      '(100 . "AcDbDimension")
      (cons 10 p1)
      (cons 11 (list (+ cx (* (+ r 35.0) (cos rad))) (+ cy (* (+ r 35.0) (sin rad))) 0.0))
      '(70 . 35)
      (cons 1 (if txt txt ""))
      '(3 . "Standard")
      '(100 . "AcDbDiametricDimension")
      (cons 15 p2)
      '(40 . 15.0)
    )
  )
)

(defun _h54-cross-center (cx cy sz lay / )
  (_h54-line (- cx sz) cy (+ cx sz) cy lay 1)
  (_h54-line cx (- cy sz) cx (+ cy sz) lay 1)
)

(defun _h54-update-assembly ( / ss i ent ed txt)
  ;; Update material note: 150x50x4.2t -> 100x50x4.2t + 50x50x4.2t
  (setq ss (ssget "X" '((0 . "TEXT,MTEXT"))))
  (if ss
    (progn
      (setq i 0)
      (while (< i (sslength ss))
        (setq ent (ssname ss i))
        (setq ed (entget ent))
        (setq txt (cdr (assoc 1 ed)))
        (if (and txt (wcmatch txt "*150x50x4.2t*"))
          (progn
            (setq ed (subst (cons 1 "2. 자재  100x50+50x50x4.2t 강관 (150x50 대체)") (assoc 1 ed) ed))
            (entmod ed)
            (entupd ent)
          )
        )
        (setq i (1+ i))
      )
    )
  )
  ;; Add 50x50 + 100x50 split lines & X-markers at 4 corner posts in Plan View
  ;; Bottom-Left (X=9405.6..9455.6, Y=3225.2..3375.2)
  (_h54-line 9405.6 3275.2 9455.6 3275.2 "0" 3)
  (_h54-line 9405.6 3225.2 9455.6 3275.2 "0" 3)
  (_h54-line 9455.6 3225.2 9405.6 3275.2 "0" 3)
  (_h54-line 9405.6 3275.2 9455.6 3375.2 "0" 3)
  (_h54-line 9455.6 3275.2 9405.6 3375.2 "0" 3)
  ;; Bottom-Right (X=12015.6..12065.6, Y=3225.2..3375.2)
  (_h54-line 12015.6 3275.2 12065.6 3275.2 "0" 3)
  (_h54-line 12015.6 3225.2 12065.6 3275.2 "0" 3)
  (_h54-line 12065.6 3225.2 12015.6 3275.2 "0" 3)
  (_h54-line 12015.6 3275.2 12065.6 3375.2 "0" 3)
  (_h54-line 12065.6 3275.2 12015.6 3375.2 "0" 3)
  ;; Top-Left (X=9405.6..9455.6, Y=6335.2..6485.2)
  (_h54-line 9405.6 6435.2 9455.6 6435.2 "0" 3)
  (_h54-line 9405.6 6435.2 9455.6 6485.2 "0" 3)
  (_h54-line 9455.6 6435.2 9405.6 6485.2 "0" 3)
  (_h54-line 9405.6 6335.2 9455.6 6435.2 "0" 3)
  (_h54-line 9455.6 6335.2 9405.6 6435.2 "0" 3)
  ;; Top-Right (X=12015.6..12065.6, Y=6335.2..6485.2)
  (_h54-line 12015.6 6435.2 12065.6 6435.2 "0" 3)
  (_h54-line 12015.6 6435.2 12065.6 6485.2 "0" 3)
  (_h54-line 12065.6 6435.2 12015.6 6485.2 "0" 3)
  (_h54-line 12015.6 6335.2 12065.6 6435.2 "0" 3)
  (_h54-line 12065.6 6335.2 12015.6 6435.2 "0" 3)
)

(defun c:H54GV_CP ( / x0 y0 xMid yTop lx rx oldOsm oldEcho)
  (setq oldOsm (getvar "OSMODE"))
  (setq oldEcho (getvar "CMDECHO"))
  (setvar "OSMODE" 0)
  (setvar "CMDECHO" 0)

  ;; Ensure Dooshin template layers
  (_h54-ensure-layer "PL" 5 "CONTINUOUS")
  (_h54-ensure-layer "PLOT_BOX" 221 "CONTINUOUS")
  (_h54-ensure-layer "DIMENSIONS" 1 "CONTINUOUS")

  ;; Update assembly 150x50 -> 100x50 + 50x50
  (_h54-update-assembly)

  ;; Sheet origin: (8400, -2200), size 2970 x 4200 (yTop = 2000)
  (setq x0 8400.0)
  (setq y0 -2200.0)
  (setq yTop (+ y0 4200.0))
  (setq xMid (+ x0 1485.0))
  (setq lx (+ x0 50.0))
  (setq rx (+ xMid 50.0))

  ;; Dooshin A3x10 Sheet Border & Center Divider
  (_h54-rect x0 y0 2970.0 4200.0 "0" 7)
  (_h54-rect x0 y0 2970.0 4200.0 "PLOT_BOX" 221)
  (_h54-line xMid yTop xMid y0 "PL" 5)
  (_h54-line x0 (- yTop 420.0) (+ x0 2970.0) (- yTop 420.0) "0" 7)

  ;; Dooshin Header
  (_h54-text (+ x0 50.0) (- yTop 150.0) 50.0 "CUSTOMER: " "0" 7)
  (_h54-text (+ x0 50.0) (- yTop 250.0) 50.0 "PROJECT: [ H54GV, DFV ] ENGINE BLOCK - 덮개중자" "0" 7)
  (_h54-text (+ x0 50.0) (- yTop 350.0) 50.0 "DWG NO.: H54GV ENGINE BLOCK - 덮개중자" "0" 7)
  (_h54-text (+ x0 2470.0) (- yTop 200.0) 50.0 "NO. 1" "0" 7)
  (_h54-text (+ x0 2470.0) (- yTop 300.0) 50.0 "2026.11.27(금)" "0" 7)

  ;; ================= LEFT COLUMN: CUTTING PLAN (BOM) =================
  (_h54-text lx (- yTop 550.0) 40.0 "[CUTTING PLAN - 각관류]" "0" 3)
  (_h54-text lx (- yTop 700.0) 32.0 "1. 각관 100x100x4.2t-3260-5EA (N:205.9kg / G:205.9kg)" "0" 4)
  (_h54-text lx (- yTop 840.0) 32.0 "2. 각관 100x100x4.2t-2660-5EA (N:168.0kg / G:168.0kg)" "0" 4)
  (_h54-text lx (- yTop 980.0) 32.0 "3. 각관 100x50x4.2t-3260-2EA (N:60.9kg / G:60.9kg)" "0" 4)
  (_h54-text lx (- yTop 1120.0) 32.0 "4. 각관 100x50x4.2t-2560-2EA (N:47.8kg / G:47.8kg)" "0" 4)
  (_h54-text lx (- yTop 1260.0) 32.0 "5. 각관 100x50x4.2t-350-36EA (N:117.7kg / G:117.7kg)" "0" 4)
  (_h54-text (+ lx 40.0) (- yTop 1320.0) 26.0 "-> 기본 32EA + 코너 150x50 변경분 4EA 합산" "0" 2)
  (_h54-text lx (- yTop 1460.0) 32.0 "6. 각관 50x50x4.2t-350-4EA (N:8.5kg / G:8.5kg)" "0" 4)
  (_h54-text (+ lx 40.0) (- yTop 1520.0) 26.0 "-> 코너 150x50 변경분 (100x50 + 50x50 폭 150 맞춤)" "0" 2)

  ;; 1:1 Section Detail: 100x50 + 50x50 = 150 Width Match
  (_h54-text lx (- yTop 1750.0) 36.0 "[각관 폭 150 맞춤 상세 (1:1)]" "0" 3)
  (_h54-rect (+ lx 120.0) (- yTop 2000.0) 50.0 100.0 "0" 4)
  (_h54-rect (+ lx 124.2) (- yTop 1995.8) 41.6 91.6 "0" 4)
  (_h54-rect (+ lx 120.0) (- yTop 2050.0) 50.0 50.0 "0" 3)
  (_h54-rect (+ lx 124.2) (- yTop 2045.8) 41.6 41.6 "0" 3)
  (_h54-dim-lin (list (+ lx 120.0) (- yTop 2050.0)) (list (+ lx 170.0) (- yTop 2050.0)) (list (+ lx 145.0) (- yTop 2095.0)) 0.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ lx 170.0) (- yTop 2050.0)) (list (+ lx 170.0) (- yTop 2000.0)) (list (+ lx 220.0) (- yTop 2025.0)) 90.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ lx 170.0) (- yTop 2000.0)) (list (+ lx 170.0) (- yTop 1900.0)) (list (+ lx 220.0) (- yTop 1950.0)) 90.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ lx 120.0) (- yTop 2050.0)) (list (+ lx 120.0) (- yTop 1900.0)) (list (+ lx 65.0) (- yTop 1975.0)) 90.0 "DIMENSIONS")
  (_h54-text (+ lx 260.0) (- yTop 1960.0) 28.0 "100x50x4.2t (L=350)" "0" 4)
  (_h54-text (+ lx 260.0) (- yTop 2040.0) 28.0 "50x50x4.2t (L=350)" "0" 3)

  ;; Plate Summary on Left Column
  (_h54-text lx (- yTop 2320.0) 38.0 "[CUTTING PLAN - 철판 및 러그류]" "0" 3)
  (_h54-text lx (- yTop 2470.0) 32.0 "7. 22tx100x100-9EA (N:15.0kg / G:15.5kg) - %%C22 THRU" "0" 4)
  (_h54-text lx (- yTop 2610.0) 32.0 "8. 10tx100x100-4EA (N:3.1kg / G:3.1kg)" "0" 4)
  (_h54-text lx (- yTop 2750.0) 32.0 "9. 10tx100x150-4EA (N:3.5kg / G:4.7kg) - 크레인고리 외측" "0" 4)
  (_h54-text lx (- yTop 2890.0) 32.0 "10. 10tx100x120-4EA (N:2.5kg / G:3.8kg) - 크레인고리 내측" "0" 4)
  (_h54-text lx (- yTop 3030.0) 32.0 "11. %%C60-50-4EA (N:4.4kg / G:5.7kg) - 크레인고리 스페이서" "0" 4)
  (_h54-text lx (- yTop 3170.0) 32.0 "12. 12tx40x50-4EA (N:0.4kg / G:0.8kg) - 크레인고리 리브" "0" 4)

  ;; Total Summary
  (_h54-line lx (- yTop 3900.0) (- xMid 50.0) (- yTop 3900.0) "0" 7)
  (_h54-text lx (- yTop 4000.0) 34.0 "TOTAL : 12 ITEMS | Net: 637.7kg / Gross: 644.1kg" "0" 3)

  ;; ================= RIGHT COLUMN: SINGLE-PART SHOP DRAWINGS (DANPOOM) =================
  (_h54-text rx (- yTop 550.0) 40.0 "[단품도 - 1:1 제작도]" "0" 3)

  ;; Item 7: 22tx100x100-9EA (Ø22 hole)
  (_h54-text rx (- yTop 700.0) 32.0 "7. 22tx100x100-9EA (N:15.0kg / G:15.5kg)" "0" 4)
  (_h54-rect (+ rx 100.0) (- yTop 900.0) 100.0 100.0 "0" 4)
  (_h54-circle (+ rx 150.0) (- yTop 850.0) 11.0 "0" 4)
  (_h54-cross-center (+ rx 150.0) (- yTop 850.0) 20.0 "0")
  (_h54-dim-lin (list (+ rx 100.0) (- yTop 900.0)) (list (+ rx 200.0) (- yTop 900.0)) (list (+ rx 150.0) (- yTop 945.0)) 0.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ rx 200.0) (- yTop 900.0)) (list (+ rx 200.0) (- yTop 800.0)) (list (+ rx 255.0) (- yTop 850.0)) 90.0 "DIMENSIONS")
  (_h54-dim-dia (+ rx 150.0) (- yTop 850.0) 11.0 45.0 "" "DIMENSIONS")

  ;; Item 8: 10tx100x100-4EA
  (_h54-text rx (- yTop 1100.0) 32.0 "8. 10tx100x100-4EA (N:3.1kg / G:3.1kg)" "0" 4)
  (_h54-rect (+ rx 100.0) (- yTop 1300.0) 100.0 100.0 "0" 4)
  (_h54-dim-lin (list (+ rx 100.0) (- yTop 1300.0)) (list (+ rx 200.0) (- yTop 1300.0)) (list (+ rx 150.0) (- yTop 1345.0)) 0.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ rx 200.0) (- yTop 1300.0)) (list (+ rx 200.0) (- yTop 1200.0)) (list (+ rx 255.0) (- yTop 1250.0)) 90.0 "DIMENSIONS")

  ;; Item 9: 10tx100x150-4EA (R50 top, Ø60 hole at top-50)
  (_h54-text rx (- yTop 1500.0) 32.0 "9. 10tx100x150-4EA (N:3.5kg / G:4.7kg)" "0" 4)
  (_h54-lug-outline (+ rx 100.0) (- yTop 1750.0) 100.0 150.0 50.0 "0" 4)
  (_h54-circle (+ rx 150.0) (- yTop 1650.0) 30.0 "0" 4)
  (_h54-cross-center (+ rx 150.0) (- yTop 1650.0) 40.0 "0")
  (_h54-dim-lin (list (+ rx 100.0) (- yTop 1750.0)) (list (+ rx 200.0) (- yTop 1750.0)) (list (+ rx 150.0) (- yTop 1795.0)) 0.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ rx 200.0) (- yTop 1750.0)) (list (+ rx 200.0) (- yTop 1600.0)) (list (+ rx 260.0) (- yTop 1675.0)) 90.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ rx 100.0) (- yTop 1750.0)) (list (+ rx 100.0) (- yTop 1650.0)) (list (+ rx 45.0) (- yTop 1700.0)) 90.0 "DIMENSIONS")
  (_h54-dim-dia (+ rx 150.0) (- yTop 1650.0) 30.0 45.0 "" "DIMENSIONS")

  ;; Item 10: 10tx100x120-4EA (R50 top, Ø60 hole at top-50)
  (_h54-text rx (- yTop 1950.0) 32.0 "10. 10tx100x120-4EA (N:2.5kg / G:3.8kg)" "0" 4)
  (_h54-lug-outline (+ rx 100.0) (- yTop 2170.0) 100.0 120.0 50.0 "0" 4)
  (_h54-circle (+ rx 150.0) (- yTop 2100.0) 30.0 "0" 4)
  (_h54-cross-center (+ rx 150.0) (- yTop 2100.0) 40.0 "0")
  (_h54-dim-lin (list (+ rx 100.0) (- yTop 2170.0)) (list (+ rx 200.0) (- yTop 2170.0)) (list (+ rx 150.0) (- yTop 2215.0)) 0.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ rx 200.0) (- yTop 2170.0)) (list (+ rx 200.0) (- yTop 2050.0)) (list (+ rx 260.0) (- yTop 2110.0)) 90.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ rx 100.0) (- yTop 2170.0)) (list (+ rx 100.0) (- yTop 2100.0)) (list (+ rx 45.0) (- yTop 2135.0)) 90.0 "DIMENSIONS")
  (_h54-dim-dia (+ rx 150.0) (- yTop 2100.0) 30.0 45.0 "" "DIMENSIONS")

  ;; Item 11: Ø60-50-4EA (Spacer)
  (_h54-text rx (- yTop 2370.0) 32.0 "11. %%C60-50-4EA (N:4.4kg / G:5.7kg)" "0" 4)
  (_h54-rect (+ rx 100.0) (- yTop 2510.0) 50.0 60.0 "0" 4)
  (_h54-line (+ rx 90.0) (- yTop 2480.0) (+ rx 160.0) (- yTop 2480.0) "0" 1)
  (_h54-dim-lin (list (+ rx 100.0) (- yTop 2510.0)) (list (+ rx 150.0) (- yTop 2510.0)) (list (+ rx 125.0) (- yTop 2555.0)) 0.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ rx 150.0) (- yTop 2510.0)) (list (+ rx 150.0) (- yTop 2450.0)) (list (+ rx 205.0) (- yTop 2480.0)) 90.0 "DIMENSIONS")

  ;; Item 12: 12tx40x50-4EA (Rib)
  (_h54-text rx (- yTop 2710.0) 32.0 "12. 12tx40x50-4EA (N:0.4kg / G:0.8kg)" "0" 4)
  (_h54-tri (+ rx 100.0) (- yTop 2850.0) (+ rx 150.0) (- yTop 2850.0) (+ rx 100.0) (- yTop 2810.0) "0" 4)
  (_h54-dim-lin (list (+ rx 100.0) (- yTop 2850.0)) (list (+ rx 150.0) (- yTop 2850.0)) (list (+ rx 125.0) (- yTop 2895.0)) 0.0 "DIMENSIONS")
  (_h54-dim-lin (list (+ rx 100.0) (- yTop 2850.0)) (list (+ rx 100.0) (- yTop 2810.0)) (list (+ rx 55.0) (- yTop 2830.0)) 90.0 "DIMENSIONS")

  (setvar "OSMODE" oldOsm)
  (setvar "CMDECHO" oldEcho)
  (princ "\n[H54GV_CP] Completed Dooshin CP & Danpoom sheet.")
  (princ)
)
