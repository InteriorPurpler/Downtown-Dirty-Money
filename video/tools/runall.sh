#!/bin/bash
# records every chapter; retries with another seed if the bot fails
one() {
  ch=$1
  for seed in 1 2 3 4 5 6 7; do
    CH=$ch SEED=$seed AUDIO_SEC=240 OUT=/tmp/rec/ch$ch /tmp/t/mk.sh /tmp/t/rec.js > /tmp/rec/log_ch$ch.txt 2>&1
    if [ $? -eq 0 ]; then echo "ch$ch PASS seed $seed"; return; fi
    echo "ch$ch fail seed $seed: $(tail -1 /tmp/rec/log_ch$ch.txt)"
  done
}
(one 0; one 2; one 4) &
(one 5; one 1; one 3) &
wait
echo ALLDONE
