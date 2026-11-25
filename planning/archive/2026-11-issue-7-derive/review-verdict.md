# /code-check verdict (#7)

mode: branch
ended: enumeration
rounds: 6
inside-fix: yes
reviewed: eb501f923533b76cf9e9e7b7e22b32f46a0cc6ef
set: the tables in ExifTool 13.55's exiftool -listx holding a tag the location check reads: 211 writable Location-group tags (deleted by -Location:all=), 6 writable word-matched names outside it (excluded, none a location), and the read-only tags in 61 tables, each classed as derived, on-request, unwritable maker notes (failed row), excluded, or a non-photo format
