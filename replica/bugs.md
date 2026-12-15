# Release regression log

| Severity | Reproduction | Change and verification |
|---|---|---|
| High | Start the first race before idle preloading | Guard stale work in Router and run the cold flow three times |
| High | Interrupt a save or deliver the same purchase twice | Recover from backup and check transaction persistence in test_iap and test_game_state |
| High | Return a partial catalog or a late restore completion | Reject empty prices and verify controls and timeout messaging in test_store_entry |
| Medium | Start a loaner event with another car selected | Exclude the actual player car from rival selection in test_race_scene |
| Medium | Turn to full lock in cockpit view on low detail | Check wheel clearance and mount detail bias in test_camera_one_lens and test_detail_profile |

Open checks include native StoreKit callbacks, device frame pacing and shutdown resource warnings in the headless runner.
