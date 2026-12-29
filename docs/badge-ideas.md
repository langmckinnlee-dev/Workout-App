# Badges

181 badges: 165 are in the app, and 16 aren't yet. Those can't be worked out from
the workout log alone. Weekly and water goals can change and the old ones aren't
saved, a routine can be deleted, and challenges are gone once two people are no
longer friends. The app would have to save when these are earned.

The badges in the app are in `lib/models/badges.dart`. People may have earned
them, so their names and numbers should stay the same.

What things weigh is rounded, and an estimate for animals, dinosaurs and
buildings.

Left out on purpose: badges for losing or gaining weight, for working out many
days in a row without rest, and for going to failure. They could push someone to
overdo it. Badges for the time of day are left out because it isn't saved.

## Trophies

Every category has a trophy that goes through 10 colors: gray, bronze, emerald, silver, gold, sapphire, ruby, platinum, diamond, legend (purple). The
first badge makes it gray, every badge of the category makes it a legend, and
the other colors are spread evenly in between. A category needs at least 10
badges for that. Adding badges to one later raises what its colors take.

After legend, the counting starts again from zero the day after. Every time all
badges of the category are earned again, the trophy gets the next crown: I, II,
III and so on. For example, another 5,000 sets are needed for Reps and sets.

## Showing up (10)

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 1 | First step | Log your first workout | Easy | Yes |
| 2 | High five | Work out on 5 days | Easy | Yes |
| 3 | Getting going | Work out on 10 days | Easy | Yes |
| 4 | Quarter century | Work out on 25 days | Medium | Yes |
| 5 | Regular | Work out on 50 days | Medium | Yes |
| 6 | Hundred club | Work out on 100 days | Hard | Yes |
| 7 | Part of the furniture | Work out on 250 days | Hard | Yes |
| 8 | Five hundred strong | Work out on 500 days | Legend | Yes |
| 9 | Seven-fifty | Work out on 750 days | Legend | Yes |
| 10 | Living legend | Work out on 1,000 days | Legend | Yes |

## Staying with it (13)

Weeks in a row, so rest days are fine.

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 11 | Back for more | Work out 2 weeks in a row | Easy | Yes |
| 12 | One month strong | Work out 4 weeks in a row | Easy | Yes |
| 13 | Two months in | Work out 8 weeks in a row | Medium | Yes |
| 14 | Habit formed | Work out 12 weeks in a row | Medium | Yes |
| 15 | Sweet sixteen | Work out 16 weeks in a row | Medium | Yes |
| 16 | Half a year | Work out 26 weeks in a row | Hard | Yes |
| 17 | Three seasons | Work out 39 weeks in a row | Hard | Yes |
| 18 | Whole year | Work out 52 weeks in a row | Hard | Yes |
| 19 | Year and a half | Work out 78 weeks in a row | Legend | Yes |
| 20 | Two years deep | Work out 104 weeks in a row | Legend | Yes |
| 21 | Goal getter | Reach your weekly goal once | Easy | Not yet |
| 22 | Perfect month | Reach your weekly goal 4 weeks in a row | Medium | Not yet |
| 23 | Goal machine | Reach your weekly goal 25 times | Hard | Not yet |

## Total weight (21)

Everything you ever lifted, added up.

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 24 | Piano mover | Lift 1,000 lb in total, as much as a grand piano | Easy | Yes |
| 25 | First ton | Lift 2,000 lb in total | Easy | Yes |
| 26 | Car lifter | Lift 4,000 lb in total, as much as a car | Easy | Yes |
| 27 | Elephant in the room | Lift 12,000 lb in total, as much as an elephant | Easy | Yes |
| 28 | Dino might | Lift 15,000 lb in total, as much as a T. rex | Easy | Yes |
| 29 | Back to school | Lift 24,000 lb in total, as much as a school bus | Easy | Yes |
| 30 | Truckload | Lift 50,000 lb in total | Medium | Yes |
| 31 | Keep on trucking | Lift 80,000 lb in total, as much as a fully loaded semi truck | Medium | Yes |
| 32 | The whole herd | Lift 120,000 lb in total, as much as 10 elephants | Medium | Yes |
| 33 | Tank top | Lift 147,000 lb in total, as much as an Abrams tank | Medium | Yes |
| 34 | Cleared for takeoff | Lift 174,000 lb in total, as much as a full Boeing 737 | Medium | Yes |
| 35 | Whale lifter | Lift 300,000 lb in total, as much as a blue whale | Medium | Yes |
| 36 | Full steam ahead | Lift 400,000 lb in total, as much as a freight locomotive | Hard | Yes |
| 37 | Lady Liberty | Lift 560,000 lb in total, as much as the Statue of Liberty | Hard | Yes |
| 38 | Out of this world | Lift 925,000 lb in total, as much as the International Space Station | Hard | Yes |
| 39 | Millionaire | Lift 1,000,000 lb in total | Hard | Yes |
| 40 | Whale of a time | Lift 3,000,000 lb in total, as much as 10 blue whales | Legend | Yes |
| 41 | Lift-off | Lift 4,500,000 lb in total, as much as a Space Shuttle at launch | Legend | Yes |
| 42 | To the moon | Lift 6,200,000 lb in total, as much as the Saturn V moon rocket | Legend | Yes |
| 43 | Eight figures | Lift 10,000,000 lb in total | Legend | Yes |
| 44 | Iron lady | Lift 22,000,000 lb in total, as much as the Eiffel Tower | Legend | Yes |

## Plates (11)

The heaviest rep of any exercise.

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 45 | One plate | Lift 135 lb in one rep | Easy | Yes |
| 46 | Two plates | Lift 225 lb in one rep | Medium | Yes |
| 47 | Two plates and change | Lift 255 lb in one rep | Medium | Yes |
| 48 | Knocking on three | Lift 285 lb in one rep | Medium | Yes |
| 49 | Three plates | Lift 315 lb in one rep | Hard | Yes |
| 50 | Three plates and change | Lift 345 lb in one rep | Hard | Yes |
| 51 | Knocking on four | Lift 375 lb in one rep | Hard | Yes |
| 52 | Four plates | Lift 405 lb in one rep | Hard | Yes |
| 53 | Four plates and change | Lift 435 lb in one rep | Legend | Yes |
| 54 | Knocking on five | Lift 465 lb in one rep | Legend | Yes |
| 55 | Five plates | Lift 495 lb in one rep | Legend | Yes |

## The big lifts (19)

With a barbell. For the ones about your body weight, enter it in Settings.

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 56 | Big three | Log a bench press, a squat and a deadlift | Easy | Yes |
| 57 | Bench mark | Bench press 135 lb | Medium | Yes |
| 58 | Two-plate bench | Bench press 225 lb | Hard | Yes |
| 59 | Bench boss | Bench press 315 lb | Legend | Yes |
| 60 | Squat squad | Squat 135 lb | Medium | Yes |
| 61 | Deep strength | Squat 225 lb | Hard | Yes |
| 62 | Quadzilla | Squat 315 lb | Hard | Yes |
| 63 | Squat royalty | Squat 405 lb | Legend | Yes |
| 64 | Off the floor | Deadlift 135 lb | Easy | Yes |
| 65 | Floor it | Deadlift 225 lb | Medium | Yes |
| 66 | Grip and rip | Deadlift 315 lb | Hard | Yes |
| 67 | Gravity's rival | Deadlift 405 lb | Legend | Yes |
| 68 | Over the top | Overhead press 95 lb | Medium | Yes |
| 69 | Sky's the limit | Overhead press 135 lb | Hard | Yes |
| 70 | Lifting myself | Bench press your own body weight | Hard | Yes |
| 71 | One and a half | Squat 1.5 times your body weight | Hard | Yes |
| 72 | Double up | Deadlift twice your body weight | Legend | Yes |
| 73 | Halfway to a thousand | Get 500 lb from your best bench press, squat and deadlift added up | Medium | Yes |
| 74 | Thousand-pound club | Get 1,000 lb from your best bench press, squat and deadlift added up | Legend | Yes |

## Reps and sets (10)

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 75 | Rep rookie | Do 1,000 reps in total | Easy | Yes |
| 76 | Ten thousand strong | Do 10,000 reps in total | Medium | Yes |
| 77 | Fifty grand | Do 50,000 reps in total | Hard | Yes |
| 78 | Six figures | Do 100,000 reps in total | Legend | Yes |
| 79 | Twenty club | Do 20 reps in one set | Easy | Yes |
| 80 | A hundred sets | Finish 100 sets | Easy | Yes |
| 81 | Set in stone | Finish 1,000 sets | Medium | Yes |
| 82 | Set for life | Finish 5,000 sets | Hard | Yes |
| 83 | Full shift | Finish 20 sets in one workout | Medium | Yes |
| 84 | Five by five | Do 5 sets of 5 or more reps with the same weight | Medium | Yes |

## Your own body (12)

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 85 | Chin over bar | Do your first pull-up or chin-up | Medium | Yes |
| 86 | Double digits | Do 10 pull-ups in one set | Hard | Yes |
| 87 | Bar star | Do 20 pull-ups in one set | Legend | Yes |
| 88 | Pull-up centurion | Do 100 pull-ups in total | Medium | Yes |
| 89 | Extra baggage | Do a pull-up with 25 lb added | Hard | Yes |
| 90 | Plate date | Do a pull-up with 45 lb added | Legend | Yes |
| 91 | Drop and give me 20 | Do 20 push-ups in one set | Medium | Yes |
| 92 | Push-up pro | Do 50 push-ups in one set | Hard | Yes |
| 93 | A thousand push-ups | Do 1,000 push-ups in total | Medium | Yes |
| 94 | Dip dip hooray | Do 10 dips in one set | Medium | Yes |
| 95 | Hang tough | Do 15 hanging leg raises in one set | Hard | Yes |
| 96 | Steady as a plank | Time a plank of 60 seconds | Easy | Yes |

## Cardio (19)

Pauses don't count.

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 97 | Heart starter | Log your first cardio | Easy | Yes |
| 98 | Half-hour hero | Do 30 minutes of cardio in one go | Easy | Yes |
| 99 | Hour of power | Do 60 minutes of cardio in one go | Medium | Yes |
| 100 | Warm engine | Do 5 hours of cardio in total | Medium | Yes |
| 101 | Around the clock | Do 24 hours of cardio in total | Hard | Yes |
| 102 | Hundred-hour heart | Do 100 hours of cardio in total | Legend | Yes |
| 103 | Five K | Run 5 km in one go | Medium | Yes |
| 104 | Ten K | Run 10 km in one go | Hard | Yes |
| 105 | Half marathon | Run 13.1 miles in one go | Legend | Yes |
| 106 | Marathon in pieces | Go 26.2 miles in total | Medium | Yes |
| 107 | Hundred miler | Go 100 miles in total | Hard | Yes |
| 108 | Road trip | Go 500 miles in total | Legend | Yes |
| 109 | On the run | Go for a run on 10 days | Medium | Yes |
| 110 | Pedal power | Ride the bike on 10 days | Medium | Yes |
| 111 | Stairway to heaven | Use the stair climber on 10 days | Medium | Yes |
| 112 | Row your boat | Use the rowing machine on 10 days | Medium | Yes |
| 113 | Making waves | Go swimming on 10 days | Medium | Yes |
| 114 | Skipping class | Jump rope on 10 days | Medium | Yes |
| 115 | Tri it | Run, bike and swim in the same week | Hard | Yes |

## Every muscle (12)

Counts sets that mainly work the muscle.

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 116 | Push, pull, legs | Train push, pull and legs in one week | Easy | Yes |
| 117 | Head to toe | Train chest, back, shoulders, arms, core and legs in one week | Medium | Yes |
| 118 | Full tour | Train all 20 muscles in the app at least once | Medium | Yes |
| 119 | Friend of leg day | Do 25 leg workouts | Medium | Yes |
| 120 | Calf raiser | Finish 100 sets for your calves | Medium | Yes |
| 121 | Firm handshake | Finish 100 sets for your forearms | Medium | Yes |
| 122 | Treasure chest | Finish 250 sets for your chest | Hard | Yes |
| 123 | Got your back | Finish 250 sets for your back | Hard | Yes |
| 124 | Shoulder season | Finish 250 sets for your shoulders | Hard | Yes |
| 125 | Sleeve stretcher | Finish 250 sets for your arms | Hard | Yes |
| 126 | Core values | Finish 250 sets for your core | Hard | Yes |
| 127 | Tree trunks | Finish 250 sets for your legs | Hard | Yes |

## Trying things (11)

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 128 | Curious | Try 10 different exercises | Easy | Yes |
| 129 | Explorer | Try 25 different exercises | Medium | Yes |
| 130 | Seen it all | Try 50 different exercises | Hard | Yes |
| 131 | Walking encyclopedia | Try 75 different exercises | Legend | Yes |
| 132 | Toolbox | Use 5 kinds of equipment | Easy | Yes |
| 133 | Gym inventory | Use 10 kinds of equipment | Hard | Yes |
| 134 | Mix master | Do 8 different exercises in one workout | Medium | Yes |
| 135 | One of a kind | Do an exercise that wasn't in the app's list | Easy | Yes |
| 136 | One side at a time | Finish 50 sets with each side on its own | Medium | Yes |
| 137 | Creature of habit | Do the same exercise on 50 days | Hard | Yes |
| 138 | Swing by | Finish 25 sets with a kettlebell | Medium | Yes |

## Getting better (10)

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 139 | New best | Beat your best in any exercise | Easy | Yes |
| 140 | On the way up | Beat your best 10 times | Medium | Yes |
| 141 | On a roll | Beat your best 25 times | Medium | Yes |
| 142 | Record collector | Beat your best 50 times | Hard | Yes |
| 143 | Hall of fame | Beat your best 100 times | Legend | Yes |
| 144 | Triple threat | Beat your best in 3 exercises in one workout | Hard | Yes |
| 145 | Half again | Lift 1.5 times what you started with in any exercise | Medium | Yes |
| 146 | Double trouble | Lift twice what you started with in any exercise | Hard | Yes |
| 147 | Unfinished business | Lift a weight you once failed | Medium | Yes |
| 148 | Still climbing | Beat your best in the same exercise 3 months in a row | Hard | Yes |

## Special days (10)

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 149 | Welcome back | Work out again after 2 weeks or more off | Easy | Yes |
| 150 | Monday motivation | Work out on 10 Mondays | Easy | Yes |
| 151 | Weekend warrior | Work out on 10 weekends | Medium | Yes |
| 152 | Any day will do | Work out on every day of the week at least once | Medium | Yes |
| 153 | New Year's rep | Work out on January 1 | Medium | Yes |
| 154 | Spooky sets | Work out on October 31 | Medium | Yes |
| 155 | Lucky thirteen | Work out on a Friday the 13th | Medium | Yes |
| 156 | Four seasons | Work out in spring, summer, fall and winter | Hard | Yes |
| 157 | Twelve for twelve | Work out in every month of a year | Hard | Yes |
| 158 | Liftiversary | Work out a year or more after your first workout | Hard | Yes |

## Good habits (15)

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 159 | Note to self | Leave a note on an exercise | Easy | Yes |
| 160 | Dear diary | Leave a note on 10 different exercises | Easy | Yes |
| 161 | Open book | Leave a note on 25 different exercises | Hard | Yes |
| 162 | Easy does it | Log 10 exercises that felt like a 5 or less | Medium | Yes |
| 163 | Smooth operator | Log 50 exercises that felt like a 5 or less | Medium | Yes |
| 164 | Light touch | Log 100 exercises that felt like a 5 or less | Hard | Yes |
| 165 | Take a breather | Time your rest before 10 sets | Easy | Yes |
| 166 | Patience pays | Time your rest before 50 sets | Medium | Yes |
| 167 | Well rested | Time your rest before 250 sets | Hard | Yes |
| 168 | Rest assured | Time your rest before 1,000 sets | Legend | Yes |
| 169 | Rest day respect | Reach your weekly goal and still take 2 days off | Easy | Not yet |
| 170 | Creature of routine | Save your first routine | Easy | Not yet |
| 171 | First drop | Reach your water goal once | Easy | Not yet |
| 172 | Hydration week | Reach your water goal 7 days in a row | Medium | Not yet |
| 173 | Deep well | Reach your water goal on 100 days | Hard | Not yet |

## Friends and challenges (8)

| # | Badge | How to earn it | Level | In the app |
|---|---|---|---|---|
| 174 | Gym buddy | Add your first friend | Easy | Not yet |
| 175 | Game on | Spin the wheel for the first time | Easy | Not yet |
| 176 | Winner, winner | Win your first challenge week | Medium | Not yet |
| 177 | Hat trick | Win 3 challenge weeks in a row | Hard | Not yet |
| 178 | Champion | Win 10 challenge weeks | Hard | Not yet |
| 179 | Good sport | Finish 10 challenge weeks, win or lose | Medium | Not yet |
| 180 | Best of rivals | Finish 25 weeks with the same friend | Legend | Not yet |
| 181 | Full wheel | Do all 14 kinds of challenge | Legend | Not yet |
