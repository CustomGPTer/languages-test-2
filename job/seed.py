import json,sys
d=sys.argv[1]
s=json.load(open(d+'/settings.json')); s.update(accepted=True,prepare=5,weeklyGoal=5,restDays=[2,7],folders=["Bruce"],weightKg=82.4,birthYear=1983,qsWork=45,qsRest=15,phrases={"work":"Smash it"},planId="walkrun",planDone=[0,1,2,3]); json.dump(s,open(d+'/settings.json','w'))
w=json.load(open(d+'/workouts.json')); w[0].update(favourite=True,lastUsed=5); w.append(dict(id="mine1",name="Garage HIIT",work=40,rest=20,rounds=6,names=["Push-ups","Cartwheels"],folder="Bruce")); w.append(dict(id="mine2",name="30s on, 15s off",work=30,rest=15,rounds=10)); w.append(dict(id="mine3",name="Tabata copy",work=20,rest=10,rounds=8)); w.append(dict(id="short1",name="Short one",work=6,rest=4,rounds=2,lastUsed=1766999999999)); json.dump(w,open(d+'/workouts.json','w'))
t=1766300000000
json.dump([dict(id=f"s{i}",workoutId=a,name=n,start=t+i*86400000,end=t+i*86400000+900000,durationSec=700+i,plannedSec=900,rounds=8,totalRounds=8,completion=100,kcal=180+i,effort=5,notes="Felt good, 82.5 kg") for i,(a,n) in enumerate([("b_tabata","Tabata"),("mine1","Garage HIIT"),("plan_first_3","First six weeks: week 2, session 1")])],open(d+'/sessions.json','w'))
