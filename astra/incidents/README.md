# Watch dispatch and fire journal

This proposal runs against the tiled independent town in the Astra test project. It depends on the district traffic graph and incident damage patch. The existing untiled fixture still uses its original 60 m local response. Run `bash astra/verification/combined.sh` from the source checkout. In a prepared test project run `godot --headless -s game/astra/verify_dispatch.gd` and `godot --headless -s game/astra/verify_incidents.gd` with separate profiles.

## Proposed integration

1. The session host owns a single incident controller. Explicitly select severity 1 or 2 to participate. Zero is disabled. Start after the previous settled day. Keep the current day synchronized while reviewing the survey. The panel is for fire events. Quiet days and other hazards use the controller's observation path.
2. Add watch_panel.gd to the HUD and call bind with that controller, day, safety and careers. Pass the usable viewport rectangle to layout. Residents at risk come from the current household assignments to sites projected to close. The player may choose a different reachable site. A guard must have an existing watch assignment and a maintained path. Neither a new crew nor a vehicle is created.
3. Feed elapsed game seconds into advance only from the simulation host. Freeze during pause. The panel never runs a wall-clock timer. One watch duty may respond per day. Flooding or a changed assignment interrupts the trip. The arrival button spends three available rainwater while preserving one per living resident. Fire damage is halved. Other damage remains. Stand-down leaves the full impact and spends nothing.
4. To reload, reconstruct prior settled history using the same inputs. Validate the pending snapshot against the host's independently replayed target, day and elapsed seconds with resume_response. The controller recomputes staff, route and arrival. Saving the pending snapshot alone cannot establish elapsed time. The finalized journal records the actual outcome.

The daily review boundary, 360-second travel limit and one-duty capacity are provisional. This is a staged host test with controlled weather, credited finite starting supplies and accelerated research. It does not install automatic events or modify the live save schema. Dot still needs to integrate a trusted clock, command replay and the incident receipt type into ordinary sessions. Ambulance, evacuation transport and specialist fire-training progression remain open.

## Household recovery

Connect the watch panel's `recovery_requested(event_day, home)` signal to the host. Open `recovery_panel.gd` with the incident controller, independent session, event day, affected home ID, selected portable shelter definition, map point and usable screen rectangle. Rebind after the player changes the cursor. Refresh after each settled day. The follow-up button is visible only when a household was displaced and a listener is connected.

The case report reads the existing incident history, building repair log, stock receipts and household owner. It lists only residents displaced by that closure. Their initial bed plans and today's confirmed residences are distinct. Repair completion requires the matching consumed maintenance receipt after the incident. A later event can close the building again. A repair does not promise the former occupants their old beds.

The two actions submit ordinary repair and placement commands. Reviews are checked again before execution. Placement requires an existing, researched portable shelter, a clear site inside the housing radius and sufficient available supplies. The construction owner takes payment by stage. Nothing is reserved by viewing this panel. The shelter's beds join the existing settlement allocation after construction. No new housing priority, cash, salvage rule or automatic resident move is introduced.

The controlled dispatch fixture follows two residents through a day-six closure, four-bed shelter, zero-worker delay, day-eleven repair and expansion to 32 beds. The extra three eight-bed buildings use normal placement with explicitly credited test materials. Day fifteen confirms the two residents' interim registrations and capacity. The journal roundtrip covers accepted decisions. Full incident history still requires trusted host replay before this panel can resume after a session load.

## Survey and save boundaries

One day covers at most 32 eligible sites inside 180 m. If the nearest query overflows, the controller filters the bounded construction records for eligible sites. Existing fires with remaining fuel get the first slots. Other sites rotate in stable ID order. The count deferred appears during fire review and in damage journal entries. Deferred sites are not assessed retroactively. A day with all 32 slots occupied by ongoing fires can defer all new locations.

When a route becomes unusable after arrival, confirming service clears the invalid trip without spending water. A valid arrival that lacks water remains available to retry. Pending and final trip evidence store integer elapsed time. A walking fraction is presentation data and is recomputed on resume. The controller checks both direct and JSON-decoded evidence against independently reconstructed state.
