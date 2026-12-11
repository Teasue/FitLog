import json, uuid, os
src = '/tmp/demo-data.json'
if not os.path.exists(src):
    raise SystemExit('先跑 demo-data.py 生成 /tmp/demo-data.json')
d = json.load(open(src))
sid = lambda: str(uuid.uuid4())
plan = [("杠铃卧推", 4, 8, [(60, 8), (60, 8), (60, 7)]),
        ("上斜哑铃推举", 3, 10, [(22, 10), (22, 9)]),
        ("侧平举", 3, 15, [(8, 15)])]
ex = []
for name, ts, tr, sets in plan:
    ex.append({
        "id": sid(), "name": name, "targetSets": ts, "targetReps": tr,
        "sets": [{"id": sid(), "weight": float(w), "reps": float(r), "done": True} for w, r in sets]
                + [{"id": sid(), "weight": float(sets[-1][0]), "reps": float(tr), "done": False}
                   for _ in range(ts - len(sets))],
    })
d["session"] = {"id": sid(), "name": "推日 · 胸肩三头", "templateID": None,
                "start": 1765111200000, "exercises": ex}
json.dump(d, open('/tmp/demo-session.json', 'w'), ensure_ascii=False, indent=2)
print('session ok')
