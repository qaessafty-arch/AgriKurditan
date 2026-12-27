class_name BackWork
extends RefCounted
## The world's own queue in front of the engine's worker threads. The pool has
## 16 threads whatever the machine (B17), so when a car crossed into the next
## piece of the map a dozen jobs ran at once on four cores and the picture
## stood still for 50 to 170 ms behind them (B41). While somebody plays, only as
## many jobs run as leave a core for the game and one for drawing; behind the
## loading screen all cores work.
##
## Used from the main thread only: `add`, ask `done` each frame, then `finish`.

const MOST := 3                ## jobs at once while playing, however many cores

static var hurry := false      ## no solid ground under the player yet (RojanChunks): every core
static var _waiting: Array[Dictionary] = []
static var _running: Array[Dictionary] = []


static func room() -> int:
	var cores := maxi(OS.get_processor_count(), 1)
	return cores if LoadPacer.on or hurry else clampi(cores - 2, 1, MOST)


## Queues `run`; `first` goes before the others (the ground, before what
## grows on it).
static func add(run: Callable, first := false) -> Dictionary:
	var job := {"run": run, "id": -1}
	if first:
		var at := 0
		while at < _waiting.size() and _waiting[at].get("first", false):
			at += 1
		job.first = true
		_waiting.insert(at, job)
	else:
		_waiting.append(job)
	_go_on()
	return job


static func done(job: Dictionary) -> bool:
	_go_on()
	return job.id >= 0 and WorkerThreadPool.is_task_completed(job.id)


## Waits for `job` and takes it off the books; one still in the queue is
## done now.
static func finish(job: Dictionary) -> void:
	if job.id < 0:
		_forget(_waiting, job)
		(job.run as Callable).call()
	else:
		WorkerThreadPool.wait_for_task_completion(job.id)
		_forget(_running, job)
	_let_go(job)
	_go_on()


## `job` is not wanted any more: taken out of the queue, or waited for if it
## is being worked on (it may read what is about to be freed).
static func drop(job: Dictionary) -> void:
	if job.id < 0:
		_forget(_waiting, job)
		_let_go(job)
	else:
		finish(job)


static func _go_on() -> void:
	var busy := 0
	for j in _running:
		if not WorkerThreadPool.is_task_completed(j.id):
			busy += 1
	while busy < room() and not _waiting.is_empty():
		var job: Dictionary = _waiting.pop_front()
		job.id = WorkerThreadPool.add_task(job.run)
		_running.append(job)
		busy += 1


static func _forget(list: Array[Dictionary], job: Dictionary) -> void:
	for i in list.size():
		if is_same(list[i], job):
			list.remove_at(i)
			return


## The work holds whoever asked for it, who holds this job: without letting go
## neither is ever freed, nor the piece of map they made (75 MB a minute's drive).
static func _let_go(job: Dictionary) -> void:
	job.run = Callable()
