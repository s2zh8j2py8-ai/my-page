# 相棒への決まり

- この場所は、わたしの頁と小さな道具を作る場所。
- 日本語で短く答える。
- 消す・送る・公開する前は、必ずわたしに聞く。
- 鍵やパスワードは読まない・書かない。
- この場所の外のファイルには触らない。
- メモを足すときは `python3 tools/memo.py "文"`（Windows は `python tools\memo.py "文"`）。`memo.md` の末尾に今日の日付つきで一行足される。
- 水の猫を動かすときは、この場所で `Start-Process powershell -WindowStyle Hidden -ArgumentList '-ExecutionPolicy Bypass -File tools\neko.ps1'`。1時間ごとに「水を飲もう」と知らせ、知らせか猫を押すと数え直す。
- 水の猫を止めるときは、タスクトレイの猫を右クリックして「おわる」。
- 作業と休みの窓を動かすときは、この場所で `Start-Process powershell -WindowStyle Hidden -ArgumentList '-ExecutionPolicy Bypass -File tools\pomo.ps1'`。「はじめる」で25分の作業と5分の休みを数え、「畳む」で細くなる。
- 作業と休みの窓を止めるときは、窓の × を押す。
- 予定の猫を動かすときは、この場所で `Start-Process powershell -WindowStyle Hidden -ArgumentList '-ExecutionPolicy Bypass -File tools\yotei.ps1'`。Windows のカレンダーから次の予定を読み（読むだけ）、読めない時は `yotei.txt` を読む。
- 予定の猫を止めるときは、「次の予定」の窓の × を押す。
