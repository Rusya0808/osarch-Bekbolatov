sec=int(input())
hours=sec//3600
minute=(sec%3600)//60
second=sec%60
print(hours,minute,second)