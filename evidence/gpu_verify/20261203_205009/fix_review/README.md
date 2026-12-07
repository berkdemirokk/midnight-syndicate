# fx/regressions review sheets

Machine: RTX 5060 Ti desktop, phone detail profile, the capture harness (tools/gpu_verify.py and capture_boot).
Desktop frames only; nothing here is an iPhone result.

Three panels per sheet: BEFORE e222b457 (gpu_verify 20261202_075736), CLOUD ad6a026c (20261203_191912), FIX fx/regressions.

- r2_*, z_*: Istanbul frames of this run (20261203_205009).
- tri_* (Yildirim, Dolapdere and Taksim night, Nisantasi day): first fix pass, run 20261203_202149. Those tracks use the
  same code in both passes, apart from the mosque, the High day road tone and the emissive mipmaps.
- bcn_*: Barcelona Low frames from separate Garraf and Montjuic Low runs. The Barcelona High run currently segfaults on
  this machine (exit 0xC0000005, also with the cloud head 815b4b2f), so there are no Barcelona High frames.
- asphalt_02_scan_pristine_vs_fix.jpg: the pristine Poly Haven scan (left) and the shipped scan (right). Only the
  through-tile crack is removed.
