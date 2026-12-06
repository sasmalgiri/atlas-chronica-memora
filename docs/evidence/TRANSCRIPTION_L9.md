# L9 on-device transcription — measured (2026-12-07)

Love programme L9: "Recordings are transcribed well on the Mac, without Google."

## How it was measured

`KalsmritikoshTests/TranscriptionQualityTests.swift` (switched on only for a measured run; committed off; never on hosted CI).
An interview-like script (names, dates, an amount, an invoice number) was spoken into audio files by four of the Mac's own
voices (US, UK, Indian and Australian English), then transcribed on this Mac by the app's own transcriber — Apple's on-device
speech recognition through `PiecedTranscriber` (recordings over 7 minutes are cut into overlapping 5-minute pieces). Nothing
was sent anywhere. Word error rate (WER) = substitutions + deletions + insertions over the script's words.

## Result

| Recording | Length | WER (raw) |
|---|---|---|
| en-US voice (Samantha) | 29 s | 29.9 % |
| en-GB voice (Daniel) | 30 s | 35.1 % |
| en-IN voice (Rishi) | 34 s | 26.8 % |
| en-AU voice (Karen) | 29 s | 34.0 % |
| en-US, long (two 5-minute pieces) | 8 min 47 s | 30.7 % — transcribed in 39 s |
| **Mean of the four voices** | | **31.2 %** |

**Most of the raw WER is how numbers are written, not mishearing:** "the fourth of March" comes back as "4 March", "one
thousand dollars" as "$1000", "twenty twenty six" as "20 2 6". Read as an investigator would:

- **Right in every voice:** every date (4, 9 and 12 March), the amount ($1000 / 1 000), the invoice number (7 7), "accounts
  payable manager", "Harbour Supplies", what happened (paid twice, noticed, asked the bank to recall it).
- **Wrong:** unusual surnames — "Okafor" became "oka for", "Walker" or "Opar" in all four voices; "Asha Rao" became "Vara" in two
  of four; "Northside Roofing" was lost once ("Rupin").
- **Long recordings:** the pieced path loses nothing — the 8 m 47 s recording scores the same as the short ones.

## The newer recogniser, measured and adopted (same day)

The same recordings through Apple's newer on-device recogniser (SpeechAnalyzer with its transcriber module, macOS 26):

| Recording | Older recogniser | Newer recogniser (as the app now uses it) |
|---|---|---|
| en-US (Samantha) | 29.9 % | 22.7 % |
| en-GB (Daniel) | 35.1 % | 24.7 % |
| en-IN (Rishi) | 26.8 % | 16.5 % |
| en-AU (Karen) | 34.0 % | 25.8 % |
| en-US long, 8 m 47 s, two pieces | 30.7 % in 39 s | **23.4 % in 6 s** |
| **Mean of the four voices** | **31.4 %** | **22.4 %** |

It writes dates and numbers the way documents do ("the 4th of March 2026", "77", "$1000") and heard "Daniel Okafor" correctly
with the US voice; uncommon surnames are still its weak point ("Asha Rao" → "Asharal"/"Asharow" with three voices).
**The app now uses it first on macOS 26** (`SpeechTranscriber.analyzerSegments`, one timecoded line per result with the
recogniser's own confidence); the older recogniser stays for earlier macOS and whenever the newer one cannot run.

## Verdict and next step

With the newer recogniser: good for dates, amounts, numbers and what was said; names are better but still the weak point.
The app says a transcript is the Mac's reading, shows it with timecodes and lets the investigator correct it and name the
speakers. Synthetic voices are clean audio; real phone and room recordings will score worse — the pilot's (L5) recordings are
the real test.
