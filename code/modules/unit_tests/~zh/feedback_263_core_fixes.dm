/datum/unit_test/feedback_263_windoor_hit_offset/Run()
	var/turf/base_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/attacker = allocate(/mob/living/carbon/human/consistent, base_turf)
	var/obj/item/crowbar/weapon = allocate(/obj/item/crowbar, attacker)
	var/obj/machinery/door/window/instant/north_door = allocate(/obj/machinery/door/window/instant, base_turf)
	north_door.setDir(NORTH)
	var/obj/machinery/door/window/instant/south_door = allocate(/obj/machinery/door/window/instant, base_turf)
	south_door.setDir(SOUTH)
	var/obj/machinery/door/window/instant/east_door = allocate(/obj/machinery/door/window/instant, base_turf)
	east_door.setDir(EAST)
	var/obj/machinery/door/window/instant/west_door = allocate(/obj/machinery/door/window/instant, base_turf)
	west_door.setDir(WEST)
	var/obj/structure/window/fulltile/full_win = allocate(/obj/structure/window/fulltile, base_turf)

	var/list/n_off = border_attack_visual_offset(north_door)
	var/list/s_off = border_attack_visual_offset(south_door)
	var/list/e_off = border_attack_visual_offset(east_door)
	var/list/w_off = border_attack_visual_offset(west_door)
	TEST_ASSERT(islist(n_off) && n_off[1] == 0 && n_off[2] == 13, "NORTH windoor border offset should be (0, 13).")
	TEST_ASSERT(islist(s_off) && s_off[1] == 0 && s_off[2] == -13, "SOUTH windoor border offset should be (0, -13).")
	TEST_ASSERT(islist(e_off) && e_off[1] == 13 && e_off[2] == 0, "EAST windoor border offset should be (13, 0).")
	TEST_ASSERT(islist(w_off) && w_off[1] == -13 && w_off[2] == 0, "WEST windoor border offset should be (-13, 0).")
	TEST_ASSERT_NULL(border_attack_visual_offset(full_win), "Fulltile windows must not apply directional border offsets.")

	attacker.do_item_attack_animation(north_door, ATTACK_EFFECT_PUNCH)
	var/atom/movable/flick_visual/punch_vis
	for(var/atom/movable/flick_visual/V in north_door.vis_contents)
		punch_vis = V
	TEST_ASSERT_NOTNULL(punch_vis, "Expected a flick_visual in north_door.vis_contents after punch animation.")
	TEST_ASSERT_EQUAL(punch_vis.pixel_z, 13, "Punch impact effect on NORTH windoor must be offset onto the north border pane.")

	weapon.animate_attack(attacker, north_door, ATTACK_ANIMATION_BLUNT)
	var/atom/movable/flick_visual/weapon_vis
	for(var/atom/movable/flick_visual/V in north_door.vis_contents)
		if(V != punch_vis)
			weapon_vis = V
	TEST_ASSERT_NOTNULL(weapon_vis, "Expected a weapon flick_visual in north_door.vis_contents.")
	TEST_ASSERT_EQUAL(weapon_vis.pixel_z, 13, "Weapon impact effect on NORTH windoor must be offset onto the north border pane.")

/datum/unit_test/feedback_263_drift_transition/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/list/saved_types = list()
	for(var/dx in 1 to 5)
		for(var/dy in 1 to 5)
			var/turf/T = locate(origin.x + dx, origin.y + dy, origin.z)
			if(!T || T == run_loc_floor_bottom_left || T == run_loc_floor_top_right)
				continue
			saved_types[T] = T.type
			T.ChangeTurf(/turf/open/space)
			for(var/atom/movable/AM in T)
				if(!QDELETED(AM) && !istype(AM, /obj/effect/landmark))
					qdel(AM)

	var/turf/grav_turf = locate(origin.x + 2, origin.y + 2, origin.z)
	grav_turf.ChangeTurf(/turf/open/floor/iron)
	grav_turf.AddElement(/datum/element/forced_gravity, 1)

	var/mob/living/carbon/human/consistent/walker = allocate(/mob/living/carbon/human/consistent, grav_turf)
	walker.refresh_gravity()
	TEST_ASSERT(walker.has_gravity(), "Walker should start on a gravity turf.")

	var/turf/space_east = locate(origin.x + 3, origin.y + 2, origin.z)
	walker.forceMove(space_east)
	walker.newtonian_move(dir2angle(EAST))
	TEST_ASSERT_NOTNULL(walker.drift_handler, "newtonian_move on isolated space must create drift_handler.")
	var/initial_timer = walker.drift_handler.drifting_loop.timer
	walker.set_glide_size(walker.glide_size)
	TEST_ASSERT(!walker.drift_handler.delayed, "Redundant set_glide_size(parent.glide_size) must not mark drift_handler delayed.")
	TEST_ASSERT_EQUAL(walker.drift_handler.drifting_loop.timer, initial_timer, "Redundant set_glide_size() must not push drifting_loop.timer back.")
	QDEL_NULL(walker.drift_handler)

	walker.forceMove(grav_turf)
	ADD_TRAIT(walker, TRAIT_NEGATES_GRAVITY, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(walker, TRAIT_IGNORING_GRAVITY, IGNORING_GRAVITY_NEGATION)
	walker.Move(space_east, EAST)
	TEST_ASSERT(!HAS_TRAIT_FROM(walker, TRAIT_IGNORING_GRAVITY, IGNORING_GRAVITY_NEGATION), "Stepping onto space must clear IGNORING_GRAVITY_NEGATION.")
	TEST_ASSERT_NOTNULL(walker.drift_handler, "Mob with TRAIT_NEGATES_GRAVITY stepping onto space must initiate drift instead of stalling.")
	REMOVE_TRAIT(walker, TRAIT_NEGATES_GRAVITY, TRAIT_SOURCE_UNIT_TESTS)
	QDEL_NULL(walker.drift_handler)

	grav_turf.RemoveElement(/datum/element/forced_gravity, 1)
	for(var/turf/T in saved_types)
		T.ChangeTurf(saved_types[T])
