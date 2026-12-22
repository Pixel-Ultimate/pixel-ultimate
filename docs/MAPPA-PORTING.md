# Mappa del porting: dove è finita ogni funzione della PWA

Generata da `node tools/mappa-porting.js` (non si modifica a mano). Si legge dai commenti `## PWA: nomeFunzione(...)` in testa a ogni funzione portata.
Funzioni portate finora: **318**. Per cercarne una: `node tools/mappa-porting.js planThrow`.

| Funzione della PWA | File JavaScript | Godot |
|---|---|---|
| `accOf` | `03-movimento-schemi.js` | `motore/sistemi/movimento.gd` · `acc_of` |
| `adaptOf` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `adapt_of` |
| `adhOf` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `adh_of` |
| `advanceSimulation` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `advance_simulation` |
| `ageMul` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `age_mul` |
| `agePen` | `ROLES14, SEL, agePen, makeRoster (10-sim/12-allenamenti-rose.js` | `motore/formule/generazione_rose.gd` · `age_pen` |
| `aiIso` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `ai_iso` |
| `AIK` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `aik` |
| `aimSnap` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `aim_snap` |
| `aimThreat` | `07b-intercetti.js` | `motore/sistemi/intercetti.gd` · `aim_threat` |
| `aiPick` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `ai_pick` |
| `aiProb` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `ai_prob` |
| `aiPull` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `ai_pull` |
| `aiRoster` |  | `dominio/campionati/italia/italia.gd` · `rosa_avversaria` |
| `aiTeam` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `ai_team` |
| `aiThrow` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `ai_throw` |
| `anchor` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `anchor` |
| `applyForm` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `apply_form` |
| `applyRoster` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `apply_roster` |
| `applySurnames` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `apply_surnames` |
| `assignFlight` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `assign_flight` |
| `assignMarks` | `03-movimento-schemi.js` | `motore/sistemi/schieramento.gd` · `assign_marks` |
| `athBonus` | `07d-serie-atletica.js` | `motore/sistemi/serie_atletica.gd` · `ath_bonus` |
| `athKey` | `07d-serie-atletica.js` | `motore/sistemi/serie_atletica.gd` · `ath_key` |
| `athStat` | `07d-serie-atletica.js` | `motore/sistemi/serie_atletica.gd` · `ath_stat` |
| `athSuccess` | `07d-serie-atletica.js` | `motore/sistemi/serie_atletica.gd` · `ath_success` |
| `autoCtrl` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `auto_ctrl` |
| `awayFrom` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `away_from` |
| `bestSeven` | `PW_W, PW_GAP, PW_LV, powerOfVals, rosterPower, rosterLevel, mean9, pickSeven, bestSeven (10-sim/12-allenamenti-rose.js` | `motore/formule/potenza.gd` · `best_seven` |
| `blockIds` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `block_ids` |
| `brickSet` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `brick_set` |
| `callClear` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `call_clear` |
| `callCut` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `call_cut` |
| `callIso` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `call_iso` |
| `callMax` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `call_max` |
| `callTimeout` | `18-timeout.js` | `motore/sistemi/timeout.gd` · `call_timeout` |
| `canTimeout` | `18-timeout.js` | `motore/sistemi/timeout.gd` · `can_timeout` |
| `capOf` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `cap_x` |
| `capVal` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `cap_val` |
| `catchBy` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `catch_by` |
| `catchInfo` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `catch_info` |
| `catLevel` | `12-allenamenti-rose.js` | `motore/formule/allenamenti.gd` · `cat_level` |
| `checkInjuries` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `check_injuries` |
| `clearFl` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `clear_fl` |
| `clearOut` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `clear_out` |
| `cloneMake` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `clone_make` |
| `cloneTick` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `clone_tick` |
| `closedness` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `closedness` |
| `comboFor` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `combo_for` |
| `comboKey` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `combo_key` |
| `comboOn` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `combo_on` |
| `comboReady` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `combo_ready` |
| `comboTick` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `combo_tick` |
| `computeAim` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `compute_aim` |
| `cutCap` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `cut_cap` |
| `cutting` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `cutting` |
| `cycleCtrl` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `cycle_ctrl` |
| `dangerMark` | `03-movimento-schemi.js` | `motore/sistemi/schieramento.gd` · `danger_mark` |
| `deepAppetite` | `07c-gittata.js` | `motore/sistemi/gittata.gd` · `deep_appetite` |
| `deepRun` | `07c-gittata.js` | `motore/sistemi/gittata.gd` · `deep_run` |
| `defEvt` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `def_evt` |
| `defMan` |  | `motore/partita/match_sim.gd` · `defman` |
| `devLabel` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `dev_label` |
| `devOf` | `TRAITS, traitFor, hasT, devOf (10-sim/02-overall-tratti.js` | `motore/formule/tratti.gd` · `dev_of` |
| `discZ` | `07b-intercetti.js` | `motore/sistemi/intercetti.gd` · `disc_z` |
| `diveCandidate` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `dive_candidate` |
| `diveChain` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `dive_chain` |
| `diveOffer` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `dive_offer` |
| `diveTap` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `dive_tap` |
| `doPull` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `do_pull` |
| `doThrow` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `do_throw` |
| `drillEvt` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `drill_evt` |
| `drillPark` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `drill_park` |
| `drillStart` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `drill_start` |
| `drOf` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `dr_of` |
| `dropProb` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `drop_prob` |
| `duel` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `duel` |
| `duelScore` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `duel_score` |
| `duoKey` | `11c-intesa.js` | `motore/sistemi/intesa.gd` · `duo_key` |
| `duoOf` | `11c-intesa.js` | `motore/sistemi/intesa.gd` · `duo_of` |
| `edgeOf` | `03-movimento-schemi.js` | `motore/sistemi/movimento.gd` · `edge_of` |
| `endCall` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `end_call` |
| `endDive` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `end_dive` |
| `estimateThrow` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `estimate_throw` |
| `ezCheck` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `ez_check` |
| `fatigue` | `03-movimento-schemi.js` | `motore/sistemi/movimento.gd` · `fatigue` |
| `fieldDive` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `field_dive` |
| `finishTurn` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `finish_turn` |
| `flavorAge` | `REAL_MIN, REAL_MAX, REAL_TK, realGap, flavorAge, shortSur, realRoster (10-sim/12-allenamenti-rose.js` | `motore/formule/rose_vere.gd` · `flavor_age` |
| `flavorOf` |  | `dominio/campionati/italia/italia.gd` · `flavor_of` |
| `flightAt` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `flight_at` |
| `flightS` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `flight_s` |
| `flightTime` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `flight_time` |
| `flowAll` | `28-pavimento.js` | `motore/sistemi/pavimento.gd` · `flow_all` |
| `flowFloor` | `28-pavimento.js` | `motore/sistemi/pavimento.gd` · `flow_floor` |
| `formDev` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `form_dev` |
| `giveGo` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `give_go` |
| `growBy` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `grow_by` |
| `growLeft` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `grow_left` |
| `halfAt` | `17-durata.js` | `motore/sistemi/durata.gd` · `half_at` |
| `halfTime` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `half_time` |
| `handblock` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `handblock` |
| `hbColor` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `hb_color` |
| `hbCurve` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `hb_curve` |
| `hbDur` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `hb_dur` |
| `hbProb` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `hb_prob` |
| `hbRel` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `hb_rel` |
| `hbSkill` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `hb_skill` |
| `hbWindow` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `hb_window` |
| `heroAI` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_ai` |
| `heroAimK` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_aim_k` |
| `heroAssign` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_assign` |
| `heroCd` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_cd` |
| `heroCut` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_cut` |
| `heroCutOn` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_cut_on` |
| `heroDrain` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_drain` |
| `heroDropK` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_drop_k` |
| `heroDuel` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_duel` |
| `heroDur` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_dur` |
| `heroEnd` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_end` |
| `heroGirK` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_gir_k` |
| `heroInit` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_init` |
| `heroLane` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_lane` |
| `heroLvOf` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_lv_of` |
| `heroMarkOf` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_mark_of` |
| `heroOf` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_of` |
| `heroOn` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_on` |
| `heroPass` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_pass` |
| `heroRand` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_rand` |
| `heroRange` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_range` |
| `heroReach` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_reach` |
| `heroReady` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_ready` |
| `heroReset` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_reset` |
| `heroRubata` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_rubata` |
| `heroSeen` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_seen` |
| `heroSlow` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_slow` |
| `heroStallK` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_stall_k` |
| `heroSteer` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_steer` |
| `heroTick` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_tick` |
| `heroTimeTick` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_time_tick` |
| `heroUse` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_use` |
| `heroUseAI` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_use_ai` |
| `heroWind` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_wind` |
| `heroZ` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `hero_z` |
| `idOf` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `id_of` |
| `inEZx` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `in_ez_x` |
| `inField` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `in_field` |
| `initTeams` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `init_avversari` |
| `initTeams` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `init_teams` |
| `jumpRun` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `jump_run` |
| `landDisc` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `land_disc` |
| `laneBlock` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `lane_block` |
| `laneCheck` | `07b-intercetti.js` | `motore/sistemi/intercetti.gd` · `lane_check` |
| `laneDodge` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `lane_dodge` |
| `laneOut` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `lane_out` |
| `laneR` | `07b-intercetti.js` | `motore/sistemi/intercetti.gd` · `lane_r` |
| `laneRead` | `07b-intercetti.js` | `motore/sistemi/intercetti.gd` · `lane_read` |
| `lenK` | `17-durata.js` | `motore/sistemi/durata.gd` · `len_k` |
| `lenOk` | `17-durata.js` | `motore/sistemi/durata.gd` · `len_ok` |
| `lineupIds` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `lineup_ids` |
| `loadOpp` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `load_opp` |
| `lvlF` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `lvl_f` |
| `makeLook` | `makeLook (10-sim/12-allenamenti-rose.js` | `motore/formule/aspetto.gd` · `make_look` |
| `makeRoster` | `ROLES14, SEL, agePen, makeRoster (10-sim/12-allenamenti-rose.js` | `motore/formule/generazione_rose.gd` · `make_roster` |
| `markTgt` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `mark_tgt` |
| `matchGrowth` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `match_growth` |
| `matchWinP` | `13-partite-simulate.js` | `motore/formule/partite_simulate.gd` · `match_win_p` |
| `mean9` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `mean9` |
| `migliore` | `KEYS e SHOW (10-sim/01-nucleo.js` | `motore/formule/overall.gd` · `ovr_x` |
| `mkP` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `mk_p` |
| `moveTo` | `03-movimento-schemi.js` | `motore/sistemi/movimento.gd` · `move_to` |
| `nearestTo` | `03-movimento-schemi.js` | `motore/sistemi/movimento.gd` · `nearest_to` |
| `newCounters` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `new_counters` |
| `newGame` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `new_game` |
| `newPlayer` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `new_player` |
| `oobSpot` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `oob_spot` |
| `oppBoost` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `opp_boost` |
| `oppLine` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `opp_line` |
| `oppLinesSet` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `opp_lines_set` |
| `oppNear` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `opp_near` |
| `oppSchemes` | `03-movimento-schemi.js` | `motore/sistemi/schieramento.gd` · `opp_schemes` |
| `outRestart` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `out_restart` |
| `outTurn` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `out_turn` |
| `ovrX` | `PW_W, PW_GAP, PW_LV, powerOfVals, rosterPower, rosterLevel, mean9, pickSeven, bestSeven (10-sim/12-allenamenti-rose.js` | `motore/formule/potenza.gd` · `mean9` |
| `ovrX` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `ovr_x` |
| `pairCut` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `pair_cut` |
| `pathDist` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `path_dist` |
| `pbAllowed` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `pb_allowed` |
| `pbBook` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `pb_book` |
| `pbLoose` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `pb_loose` |
| `pbPos` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `pb_pos` |
| `pbStall` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `pb_stall` |
| `pbTarget` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `pb_target` |
| `pbWait` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `pb_wait` |
| `pickCut` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `pick_cut` |
| `pickSeven` | `PW_W, PW_GAP, PW_LV, powerOfVals, rosterPower, rosterLevel, mean9, pickSeven, bestSeven (10-sim/12-allenamenti-rose.js` | `motore/formule/potenza.gd` · `pick_seven` |
| `pickSeven` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `pick_seven` |
| `placeTeams` | `03-movimento-schemi.js` | `motore/sistemi/schieramento.gd` · `place_teams` |
| `planThrow` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `plan_throw` |
| `playOnCatch` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `play_on_catch` |
| `playRead` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `play_read` |
| `poserBoost` | `24-poser.js` | `motore/sistemi/poser.gd` · `poser_boost` |
| `poserReset` | `24-poser.js` | `motore/sistemi/poser.gd` · `poser_reset` |
| `poserTick` | `24-poser.js` | `motore/sistemi/poser.gd` · `poser_tick` |
| `posOf = x.pos ||` | `KEYS e SHOW (10-sim/01-nucleo.js` | `motore/formule/overall.gd` · `pos_of` |
| `potRange` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `pot_range` |
| `potSurprise` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `pot_surprise` |
| `potX` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `pot_x` |
| `powerOfVals` | `PW_W, PW_GAP, PW_LV, powerOfVals, rosterPower, rosterLevel, mean9, pickSeven, bestSeven (10-sim/12-allenamenti-rose.js` | `motore/formule/potenza.gd` · `power_of_vals` |
| `PREC_AGE` | `PREC_AGE, PREC_W, precMap, realPrec, precMix (30-carriera/32-precocita.js` | `dominio/campionati/italia/precocita.gd` · `azzera` |
| `precMix` | `PREC_AGE, PREC_W, precMap, realPrec, precMix (30-carriera/32-precocita.js` | `dominio/campionati/italia/precocita.gd` · `mescola` |
| `precMix` | `PREC_W e precMix (30-carriera/32-precocita.js` | `motore/formule/mescola_precocita.gd` · `mescola` |
| `pullAngle` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `pull_angle` |
| `pullFwd` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `pull_fwd` |
| `pullFwX` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `pull_fw_x` |
| `pullPeriod` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `pull_period` |
| `pullPlan` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `pull_plan` |
| `pullQuality` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `pull_quality` |
| `pullSkill` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `pull_skill` |
| `pullWave` | `09-ia-lanciatore-pull.js` | `motore/sistemi/ia_lanciatore.gd` · `pull_wave` |
| `px` |  | `grafica/pittore/pittore.gd` · `_init` |
| `px` |  | `grafica/pittore/pittore.gd` · `px` |
| `rate` | `KEYS e SHOW (10-sim/01-nucleo.js` | `motore/formule/overall.gd` · `rate` |
| `reachOf` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `reach_of` |
| `reachSeen` | `07c-gittata.js` | `motore/sistemi/gittata.gd` · `reach_seen` |
| `reachZ` | `07b-intercetti.js` | `motore/sistemi/intercetti.gd` · `reach_z` |
| `reactOf` | `07b-intercetti.js` | `motore/sistemi/intercetti.gd` · `react_of` |
| `realGap` | `REAL_MIN, REAL_MAX, REAL_TK, realGap, flavorAge, shortSur, realRoster (10-sim/12-allenamenti-rose.js` | `motore/formule/rose_vere.gd` · `real_gap` |
| `realOpt` |  | `dominio/campionati/italia/italia.gd` · `real_opt` |
| `realPrec` | `PREC_AGE, PREC_W, precMap, realPrec, precMix (30-carriera/32-precocita.js` | `dominio/campionati/italia/precocita.gd` · `valore` |
| `realRoster` | `REAL_MIN, REAL_MAX, REAL_TK, realGap, flavorAge, shortSur, realRoster (10-sim/12-allenamenti-rose.js` | `motore/formule/rose_vere.gd` · `real_roster` |
| `registerThrow` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `register_throw` |
| `resetStats` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `reset_stats` |
| `resize` | `resize() in 20-ui/01-base-camera.js` | `grafica/schermo/schermo_pixel.gd` · `calcola` |
| `restoreForm` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `restore_form` |
| `restPlayers` | `03-movimento-schemi.js` | `motore/sistemi/schieramento.gd` · `rest_players` |
| `roleR = x.role || x.r || 'C'` | `KEYS e SHOW (10-sim/01-nucleo.js` | `motore/formule/overall.gd` · `role_r` |
| `rollWind` | `15-vento.js` | `motore/sistemi/vento.gd` · `roll_wind` |
| `roster` |  | `dominio/campionati/italia/italia.gd` · `rosa_anteprima` |
| `rosterLevel` | `PW_W, PW_GAP, PW_LV, powerOfVals, rosterPower, rosterLevel, mean9, pickSeven, bestSeven (10-sim/12-allenamenti-rose.js` | `motore/formule/potenza.gd` · `roster_level` |
| `rosterPower` | `PW_W, PW_GAP, PW_LV, powerOfVals, rosterPower, rosterLevel, mean9, pickSeven, bestSeven (10-sim/12-allenamenti-rose.js` | `motore/formule/potenza.gd` · `roster_power` |
| `round` | `KEYS e SHOW (10-sim/01-nucleo.js` | `motore/formule/overall.gd` · `ovr` |
| `schFit` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `sch_fit` |
| `scoreGoal` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `score_goal` |
| `seenTop` | `03-movimento-schemi.js` | `motore/sistemi/schieramento.gd` · `seen_top` |
| `segDist` | `00-inizio.js` | `motore/partita/campo.gd` · `seg_dist` |
| `selfTestRun` |  | `motore/diagnostica/suite_motore.gd` · `esegui_passo` |
| `separate` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `separate` |
| `setLineup` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `set_lineup` |
| `setSquad` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `set_squad` |
| `settleTgt` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `settle_tgt` |
| `setWind` | `15-vento.js` | `motore/sistemi/vento.gd` · `set_wind` |
| `setWx` | `15-vento.js` | `motore/sistemi/vento.gd` · `set_wx` |
| `shortSur` | `REAL_MIN, REAL_MAX, REAL_TK, realGap, flavorAge, shortSur, realRoster (10-sim/12-allenamenti-rose.js` | `motore/formule/rose_vere.gd` · `short_sur` |
| `shortSur` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `short_sur` |
| `sigmaOf` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `sigma_of` |
| `simInjP` | `13-partite-simulate.js` | `motore/formule/partite_simulate.gd` · `sim_inj_p` |
| `simMatch` | `13-partite-simulate.js` | `motore/formule/partite_simulate.gd` · `sim_match` |
| `simParts` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `sim_parts` |
| `simPointP` | `13-partite-simulate.js` | `motore/formule/partite_simulate.gd` · `sim_point_p` |
| `situationLabel` | `18-timeout.js` | `motore/sistemi/timeout.gd` · `situation_label` |
| `skirt` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `skirt` |
| `spaceClear` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `space_clear` |
| `specBonus` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `spec_bonus` |
| `specRoom` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `spec_room` |
| `sprDraw` |  | `grafica/pittore/pittore.gd` · `sprite` |
| `spreadFrom` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `spread_from` |
| `sprintCost` | `03-movimento-schemi.js` | `motore/sistemi/movimento.gd` · `sprint_cost` |
| `sprinting` | `03-movimento-schemi.js` | `motore/sistemi/movimento.gd` · `sprinting` |
| `startPlay` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `start_play` |
| `startPoint` | `03-movimento-schemi.js` | `motore/sistemi/schieramento.gd` · `start_point` |
| `startSecondHalf` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `start_second_half` |
| `statOrig` | `01-nucleo.js` | `motore/sistemi/preparazione.gd` · `stat_orig` |
| `statsLineaDifesa` | `UT_OFF, utStats, statsLineaDifesa (10-sim/22-statistiche-da-overall.js` | `motore/formule/statistiche_da_overall.gd` · `stats_linea_difesa` |
| `sToU` | `07b-intercetti.js` | `motore/sistemi/intercetti.gd` · `s_to_u` |
| `streakMod` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `streak_mod` |
| `talOf` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `tal_of` |
| `teamIdentity` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `team_identity` |
| `tempoAI` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `tempo_ai` |
| `tempoOn` | `27-superpoteri.js` | `motore/sistemi/superpoteri.gd` · `tempo_on` |
| `testMatch` |  | `motore/diagnostica/suite_base.gd` · `test_match` |
| `thinkFor` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `think_for` |
| `throwComf` | `07c-gittata.js` | `motore/sistemi/gittata.gd` · `throw_comf` |
| `throwH` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `throw_h` |
| `throwInfo` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `throw_info` |
| `throwMax` | `07c-gittata.js` | `motore/sistemi/gittata.gd` · `throw_max` |
| `timeoutRescheme` | `18-timeout.js` | `motore/sistemi/timeout.gd` · `timeout_rescheme` |
| `tmoLeft` | `18-timeout.js` | `motore/sistemi/timeout.gd` · `tmo_left` |
| `trainCategory` | `12-allenamenti-rose.js` | `motore/formule/allenamenti.gd` · `train_category` |
| `trainExpect` | `12-allenamenti-rose.js` | `motore/formule/allenamenti.gd` · `train_expect` |
| `trainGain` | `12-allenamenti-rose.js` | `motore/formule/allenamenti.gd` · `train_gain` |
| `trainRisk` | `12-allenamenti-rose.js` | `motore/formule/allenamenti.gd` · `train_risk` |
| `traitFor` | `TRAITS, traitFor, hasT, devOf (10-sim/02-overall-tratti.js` | `motore/formule/tratti.gd` · `trait_for` |
| `trustOf` | `07c-gittata.js` | `motore/sistemi/gittata.gd` · `trust_of` |
| `tryCatch` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `try_catch` |
| `tryHandblock` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `try_handblock` |
| `ttr` | `03-movimento-schemi.js` | `motore/sistemi/movimento.gd` · `ttr` |
| `turnover` | `08-prese-duelli.js` | `motore/sistemi/prese.gd` · `turnover` |
| `twoLines` | `12-allenamenti-rose.js` | `motore/sistemi/rose_sim.gd` · `two_lines` |
| `update` | `10-punto-update.js` | `motore/sistemi/punto.gd` · `update` |
| `updateAttackers` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `update_attackers` |
| `updateCall` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `update_call` |
| `updateDefenders` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `update_defenders` |
| `updateDisc` | `07-lanci.js` | `motore/sistemi/lanci.gd` · `update_disc` |
| `updatePlay` | `03-movimento-schemi.js` | `motore/sistemi/playbook.gd` · `update_play` |
| `useLines` | `03-movimento-schemi.js` | `motore/sistemi/schieramento.gd` · `use_lines` |
| `UT_OFF` | `UT_OFF, utStats, statsLineaDifesa (10-sim/22-statistiche-da-overall.js` | `motore/formule/statistiche_da_overall.gd` · `_mk` |
| `utStats` | `UT_OFF, utStats, statsLineaDifesa (10-sim/22-statistiche-da-overall.js` | `motore/formule/statistiche_da_overall.gd` · `ut_stats` |
| `visOf` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `vis_of` |
| `vmaxOf` | `03-movimento-schemi.js` | `motore/sistemi/movimento.gd` · `vmax_of` |
| `wanderW` | `04-ia-attacco.js` | `motore/sistemi/ia_attacco.gd` · `wander_w` |
| `weatherFor` | `15-vento.js` | `motore/sistemi/vento.gd` · `weather_for` |
| `windFor` | `15-vento.js` | `motore/sistemi/vento.gd` · `wind_for` |
| `windOn` | `15-vento.js` | `motore/sistemi/vento.gd` · `wind_on` |
| `xpParts` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `xp_parts` |
| `xpTotal` | `10-sim/11-progressione.js` | `motore/formule/progressione.gd` · `xp_total` |
| `zoneAssign` | `05-ia-difesa.js` | `motore/sistemi/ia_difesa.gd` · `zone_assign` |
| `zoneDef` | `07b-intercetti.js` | `motore/sistemi/intercetti.gd` · `zone_def` |
