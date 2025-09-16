extends Resource
class_name UnitJobTemplate

@export_enum("magi", "attacker", "healer", "defender", "allrounder")
var job_id: String = "allrounder"

func to_runtime_data() -> Dictionary:
	return {
		"default_job_id": job_id,
		"current_job_id": job_id
	}
