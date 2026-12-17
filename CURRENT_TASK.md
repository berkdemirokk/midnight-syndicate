CURRENT_TASK — Verify the combined codex/se17-fix-16 candidate. No Apple upload or review until every release blocker is closed.
ACCEPTANCE_CRITERIA — Keep all five cars, traffic density, collision geometry, ownership, saves, Mobile and existing thresholds. Use the normal push runs once.
CHANGED_FILES — 0cfd289df keeps traffic clear of rising pavement and narrowing spawns. Includes shared roadblock math, standalone drivers, finish camera and automatic throttle release.
EVIDENCE — a3967dbab 1751/1751 CI, 73/73 Istanbul, 12/12 dev. Dolapdere isolated before/after 4→0 stuck, 1→0 reset, 1→1 traffic hits. Traffic tests 21/21. 78a2d8082 Windows replay/retry/reload, stereo clip and 1080p High 60 FPS p99 17.82 ms. Evidence in ../Final001.
NEXT_TASK — Check final CI and career, especially Bogaz (9 stuck in the previous career, 0 isolated) and Dolapdere. Verify final EXE+PCK. Physical iPhone, StoreKit and public privacy still required. Separate seven engine texture RIDs from ObjectDB.
