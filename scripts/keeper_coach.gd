extends RefCounted
## Read-only explanations of the active session. Coaching never rolls or saves.

const NAMES := {"fight": "斗殴", "agility": "敏捷", "observe": "观察", "reason": "推理", "resolve": "意志", "sanity": "理智"}


static func _power(base: int, exponent: int) -> int:
	var answer := 1
	for index in exponent:
		answer *= base
	return answer


static func exact_odds(threshold: int, dice: int = 0) -> Dictionary:
	# Condition on the shared ones digit, then count independent tens digits.
	# For ones=0, tens=0 represents 100, not zero.
	threshold = clampi(threshold, 0, 100)
	dice = clampi(dice, -2, 2)
	var count := 1 + absi(dice)
	var tens_total := _power(10, count)
	var numerator := 0
	for ones in 10:
		var good := 0
		if ones == 0:
			good = mini(9, threshold / 10) + (1 if threshold == 100 else 0)
		elif threshold >= ones:
			good = mini(10, (threshold - ones) / 10 + 1)
		numerator += _power(good, count) if dice < 0 else tens_total - _power(10 - good, count)
	var denominator := tens_total * 10
	return {"numerator": numerator, "denominator": denominator, "probability": float(numerator) / denominator}


static func breakdown(session: Object, check: Dictionary) -> Dictionary:
	var skill: String = check.get("skill", "observe")
	var base: int = session.sanity if skill == "sanity" else int(session.investigator.get("skills", {}).get(skill, 35 if skill == "fight" else 50))
	var equipment := int(session.equipment().get("fight_bonus", 0)) if skill == "fight" else 0
	var injury := int(session.injury_penalty()) if skill in ["fight", "agility"] else 0
	var threshold: int = session.check_threshold(check)
	var text := "当前理智 %d；理智检定直接使用此值" % base
	if skill != "sanity":
		var physical := skill in ["fight", "agility"]
		var adjusted: int = clampi(base + equipment - injury, 0, 99) if physical else base
		text = "基础 %d + 装备 %d − 伤势 %d = %d%s" % [base, equipment, injury, adjusted, "（先限制在 0–99）" if physical else ""]
		if check.has("difficulty"):
			var divisor: float = {"regular": 1.0, "hard": 2.0, "extreme": 5.0}[check.difficulty]
			text += "；%s ÷ %d 向下取整 → %d" % [{"regular": "常规", "hard": "困难", "extreme": "极难"}[check.difficulty], int(divisor), threshold]
		else:
			text += "；加 50 − 难度 %d，再限制在 5–95 → %d" % [int(check.get("dc", 50)), threshold]
		if physical and session.hp == 0:
			text = "生命为 0：斗殴、敏捷阈值直接为 0；装备和难度不能提高它。"
	var odds := exact_odds(threshold, int(check.get("dice", 0)))
	return {"base": base, "equipment": equipment, "injury": injury, "threshold": threshold, "text": text, "odds": odds}


static func _outcome(session: Object, destination: String, choice: Dictionary) -> String:
	var outcome: Dictionary = {}
	for scene: Dictionary in session.story.get("scenes", []):
		if scene.id == destination:
			outcome = scene
			break
	var parts := PackedStringArray()
	if outcome.has("damage"):
		var guard := int(session.equipment().get("guard", 0))
		if choice.has("equip"):
			guard = 0
			for gear: Dictionary in session.story.get("equipment", []):
				if gear.id == choice.equip:
					guard = int(gear.get("guard", 0))
		if choice.get("treat", false):
			guard = 0
		parts.append("入场伤害 %d–%d，本行动装备结算后 %d–%d" % [outcome.damage[0], outcome.damage[1], maxi(0, int(outcome.damage[0]) - guard), maxi(0, int(outcome.damage[1]) - guard)])
	if outcome.has("sanity_loss"):
		parts.append("入场理智损失 %d–%d" % [outcome.sanity_loss[0], outcome.sanity_loss[1]])
	if parts.is_empty():
		parts.append("未标注入场伤害或理智损失")
	parts.append("同一场景的入场损失只在首次到访触发")
	return "；".join(parts)


static func actions(session: Object) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var choices: Array = session.current().get("choices", [])
	for index in choices.size():
		var choice: Dictionary = choices[index]
		var reasons: PackedStringArray = session.lock_reasons(choice)
		var row := {"index": index, "label": choice.label, "available": reasons.is_empty(), "locks": reasons, "text": ""}
		var text := PackedStringArray()
		if choice.has("check"):
			var info := breakdown(session, choice.check)
			row["check"] = info
			row["skill"] = choice.check.skill
			var dice := int(choice.check.get("dice", 0))
			text.append("%s：掷值 ≤ %d；成功率 %.2f%%" % [NAMES.get(choice.check.skill, choice.check.skill), info.threshold, info.odds.probability * 100.0])
			text.append(info.text)
			text.append("%d 个%s骰：共用个位，%s十位组合；00 按 100" % [absi(dice), "奖励" if dice >= 0 else "惩罚", "取最低" if dice >= 0 else "取最高"] if dice != 0 else "普通百分骰：00 按 100")
			text.append("成功：" + _outcome(session, choice.to, choice))
			text.append("失败：" + _outcome(session, choice.check.fail, choice))
		else:
			text.append("无需掷骰；" + _outcome(session, choice.to, choice))
		if choice.get("treat", false):
			text.append("治疗在行动判定之后生效，最多回复 %d 生命，并耗尽当前治疗装备" % int(session.equipment().get("heal", 0)))
		if choice.has("equip"):
			text.append("选择后替换唯一随身装备位；装备在本行动的判定之后更换")
		text.append("耗时 %d 分钟；完成时累计 %d 分钟" % [int(choice.get("minutes", 0)), session.elapsed_minutes + int(choice.get("minutes", 0))])
		if not reasons.is_empty():
			text.append("暂不能选：" + "；".join(reasons))
		row.text = "\n".join(text)
		rows.append(row)
	return rows


static func comparison(rows: Array[Dictionary]) -> String:
	var fight: Dictionary = {}
	var escape: Dictionary = {}
	for row in rows:
		if row.available and row.get("skill", "") == "fight":
			if fight.is_empty() or row.check.odds.probability > fight.check.odds.probability:
				fight = row
		if row.available and row.get("skill", "") == "agility":
			if escape.is_empty() or row.check.odds.probability > escape.check.odds.probability:
				escape = row
	if fight.is_empty() or escape.is_empty():
		return "先看可用行动与失败的代价；无需掷骰的路线也值得比较。"
	return "当前交手成功率 %.2f%%，敏捷行动 %.2f%%。%s两项失败代价分别列在下方；成功率较高也不能保证成功。" % [fight.check.odds.probability * 100.0, escape.check.odds.probability * 100.0, "敏捷更有把握，可考虑保持距离。" if escape.check.odds.probability > fight.check.odds.probability else "交手的把握不低于敏捷行动，仍须比较受伤风险。"]


static func show(ui: Object) -> void:
	var session: Object = ui._session
	var scene: Dictionary = session.current()
	var body: VBoxContainer = ui._open_modal("守秘人陪练", "当前场景的行动比较 · 查看不会推进剧情")
	if scene.is_empty() or not scene.get("ending", "").is_empty():
		body.add_child(ui._wrap("本段已结束。开始新调查后，可在行动前随时查看陪练。", ui.MUTED, 18))
		return
	var rows := actions(session)
	body.add_child(ui._wrap(comparison(rows), ui.ACCENT, 18))
	body.add_child(ui._wrap("百分比依据当前生命、装备和骰制精确计算。代价仅列作者标注的入场效果，后续选择仍需现场判断。", ui.MUTED, 16))
	for row in rows:
		body.add_child(ui._line())
		body.add_child(ui._wrap(str(row.label), ui.INK, 19))
		body.add_child(ui._wrap(row.text, ui.MUTED if row.available else ui.DANGER, 17))
		if row.available:
			body.add_child(ui._button("选择此行动", ui._choose_evidence.bind(int(row.index)), "quiet"))
