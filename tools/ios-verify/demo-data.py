import json, uuid, random, datetime, math

random.seed(7)
TODAY = datetime.date(2026, 12, 7)
def key(d): return d.isoformat()
def ms(d, h=8, m=0):
    dt = datetime.datetime(d.year, d.month, d.day, h, m)
    return dt.timestamp()*1000

FOODS = [
    ("鸡胸肉", 165, 31, 0, 3.6), ("白米饭", 116, 2.6, 25.9, 0.3),
    ("全麦面包", 247, 13, 41, 3.4), ("鸡蛋", 143, 12.6, 0.7, 9.5),
    ("香蕉", 89, 1.1, 22.8, 0.3), ("牛奶", 54, 3.0, 5.0, 3.2),
    ("燕麦", 389, 16.9, 66.3, 6.9), ("三文鱼", 208, 20.4, 0, 13.4),
    ("西兰花", 34, 2.8, 6.6, 0.4), ("红薯", 86, 1.6, 20.1, 0.1),
    ("牛肉", 250, 26, 0, 15), ("酸奶", 72, 3.5, 5.0, 3.5),
    ("蛋白粉", 375, 75, 10, 5), ("花生酱", 588, 25, 20, 50),
]

def meal(slot, name, grams, per100, hour):
    k,p,c,f = per100
    r = grams/100
    return {
        "id": str(uuid.uuid4()), "slot": slot, "name": name, "grams": grams,
        "kcal": round(k*r,1), "p": round(p*r,1), "c": round(c*r,1), "f": round(f*r,1),
        "time": ms(TODAY, hour), "foodId": None,
    }

TEMPLATES_NAMES = ["推日 · 胸肩三头", "拉日 · 背二头", "腿日 · 下肢"]
EX = {
    0: [("杠铃卧推", 60, 8), ("上斜哑铃推举", 22, 10), ("侧平举", 8, 15), ("绳索下压", 25, 12)],
    1: [("引体向上", 0, 8), ("杠铃划船", 50, 8), ("面拉", 20, 15), ("杠铃弯举", 25, 10)],
    2: [("深蹲", 80, 8), ("罗马尼亚硬拉", 70, 8), ("腿举", 120, 12), ("提踵", 40, 15)],
}

def workout(day, tindex, progress=1.0):
    start = ms(day, 19, 0)
    dur = int((52 + random.randint(0,14)) * 60 * 1000)
    sets = []
    for ex, w, reps in EX[tindex]:
        n = 3
        for i in range(n):
            sets.append({
                "id": str(uuid.uuid4()), "exercise": ex,
                "weight": float(w) if w else 0.0,
                "reps": float(reps - (2 if i == 2 else 0)),
                "done": True,
            })
    return {"id": str(uuid.uuid4()), "name": TEMPLATES_NAMES[tindex],
            "templateId": None, "start": start, "end": start + dur, "sets": sets}

days = {}
for i in range(30):
    d = TODAY - datetime.timedelta(days=29-i)
    wd = d.weekday()
    meals = []
    meals.append(meal("breakfast", "燕麦", 60, FOODS[6][1:], 8) if False else {
        "id": str(uuid.uuid4()), "slot": "breakfast", "name": "燕麦", "grams": 60,
        "kcal": round(389*0.6,1), "p": round(16.9*0.6,1), "c": round(66.3*0.6,1), "f": round(6.9*0.6,1),
        "time": ms(d, 7, 40), "foodId": None})
    meals.append({
        "id": str(uuid.uuid4()), "slot": "breakfast", "name": "鸡蛋", "grams": 100,
        "kcal": 143.0, "p": 12.6, "c": 0.7, "f": 9.5, "time": ms(d, 7, 45), "foodId": None})
    meals.append({
        "id": str(uuid.uuid4()), "slot": "lunch", "name": "鸡胸肉", "grams": 180,
        "kcal": round(165*1.8,1), "p": round(31*1.8,1), "c": 0.0, "f": round(3.6*1.8,1),
        "time": ms(d, 12, 20), "foodId": None})
    meals.append({
        "id": str(uuid.uuid4()), "slot": "lunch", "name": "白米饭", "grams": 220,
        "kcal": round(116*2.2,1), "p": round(2.6*2.2,1), "c": round(25.9*2.2,1), "f": round(0.3*2.2,1),
        "time": ms(d, 12, 22), "foodId": None})
    meals.append({
        "id": str(uuid.uuid4()), "slot": "dinner", "name": "三文鱼", "grams": 150,
        "kcal": round(208*1.5,1), "p": round(20.4*1.5,1), "c": 0.0, "f": round(13.4*1.5,1),
        "time": ms(d, 18, 40), "foodId": None})
    meals.append({
        "id": str(uuid.uuid4()), "slot": "dinner", "name": "红薯", "grams": 200,
        "kcal": round(86*2,1), "p": round(1.6*2,1), "c": round(20.1*2,1), "f": round(0.1*2,1),
        "time": ms(d, 18, 45), "foodId": None})
    if not (i == 27):  # 上周少记一天，制造非连续
        meals.append({
            "id": str(uuid.uuid4()), "slot": "snack", "name": "酸奶", "grams": 200,
            "kcal": round(72*2,1), "p": round(3.5*2,1), "c": round(5*2,1), "f": round(3.5*2,1),
            "time": ms(d, 16, 10), "foodId": None})

    workouts = []
    if wd in (0, 1, 3, 5) and i != 27:
        workouts.append(workout(d, {0:0,1:1,3:2,5:0}[wd]))

    weight = round(72.6 - i*0.055 + random.uniform(-0.15, 0.15), 1)
    bodyfat = round(19.8 - i*0.035 + random.uniform(-0.1, 0.1), 1) if i % 3 == 0 else None
    entry = {
        "meals": meals, "workouts": workouts,
        "water": random.choice([1500, 1750, 2000, 2250, 2500, 2750, 3000]),
        "weight": weight,
    }
    if bodyfat is not None: entry["bodyFat"] = bodyfat
    days[key(d)] = entry

data = {
    "version": 1,
    "profile": {"name": "Demo", "sex": "male", "age": 28, "height": 178.0,
                "weight": days[key(TODAY)]["weight"], "targetWeight": 68.0, "activity": "moderate"},
    "goals": {"kcal": 2200, "protein": 150, "carbs": 230, "fat": 70, "water": 2500, "workoutsPerWeek": 4},
    "favorites": [], "recent": [],
    "days": days,
    "settings": {"theme": "auto", "restSeconds": 90,
                 "ai": {"baseUrl": "https://api.deepseek.com/v1", "model": "deepseek-chat", "apiKey": ""}},
}
json.dump(data, open('/tmp/demo-data.json','w'), ensure_ascii=False, indent=2)
print("days:", len(days))
tot = sum(sum(m["kcal"] for m in v["meals"]) for v in days.values())/len(days)
print("avg kcal/day:", round(tot,1))
print("workouts:", sum(len(v["workouts"]) for v in days.values()))
print("today meals kcal:", round(sum(m["kcal"] for m in days[key(TODAY)]["meals"]),1))
