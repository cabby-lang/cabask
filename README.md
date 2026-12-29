# CabAsk

A digital assistant, in [Cabby](https://github.com/cabby-lang/cabby), for a phone and the desktop, in the suite's look (cards apart, in Cabpatch's Cabby style).

```sh
cabask
```

Ask by speaking or by typing. Out of the box it works offline: what you ask is made out on the phone or computer itself, with nothing sent anywhere. Switch Gemini on in the settings and it answers questions too.

## What it does

| Ask | What happens |
|---|---|
| "What time is it?", "What's the date?" | said |
| "Set a timer for 10 minutes", "Remind me in 20 minutes to take the bread out" | a timer, counted down in the conversation; it rings even with CabAsk closed (Android's alarm clock on a phone, Cabpatch's ringer on the desktop) |
| "Wake me up at 7", "Set an alarm for 6:30 tomorrow" | an alarm |
| "Put guitar with Sam on Thursday at four, and remind me an hour before", "Remind me to call Mum at half past six" | an event in CabLife's calendar, with its reminder |
| "What's on tomorrow?", "What do I have on Friday?" | the day's events, from CabLife |
| "Text Sam I'm running ten minutes late", "Send a text to Mum saying see you soon" | the text shown first, sent only when you tap **Send** |
| "Call Sam" | shown first, called only when you tap **Call** |
| "Open CabDrum" | the app opened |
| "Turn the volume up", "Set the volume to 40", "Mute", "Brightness down", "Torch on" | done |
| "Open Wi-Fi settings" | the phone's own settings page |
| "What can you do?" | said |

Texts and calls always wait for you. Looking things up, timers, your calendar and opening apps happen straight away.

On a computer, texts and calls go through the phone linked to it, as CabMessage and CabCall's do (CabMessage's **Link to a computer**). The contacts are the phone's.

## Gemini

In the settings (the gear), **Thinking with: Gemini (free)**, then paste your Gemini key. If CabTalk already has your key, CabAsk uses that one. Anything the offline brain doesn't know is then asked of Gemini: questions, facts, putting something into Latin, and requests said in ways it doesn't recognise. Gemini's answer can still be one of the things above, such as a text, which is shown first as always.

The key is kept in the keyring, or in a file only you can read (`~/.local/share/cabask/gemini-key`). Each request is written to `~/.local/share/cabask/gemini.log`, never with the key, so you can see what was asked and how long it took.

## Speaking

- **On a phone:** tap the microphone and speak. CabAsk listens with the phone's own speech recognizer (many work without the internet) and shows your words as you say them. It asks what you said when you pause. Its answers are said aloud, which you can turn off in the settings.
- **On a computer:** the microphone records until you tap it again, and Whisper (whisper.cpp) hears it, the same way CabTalk does. Answers are shown, not said aloud.

### The phone's assistant

In the settings, **Be the phone's assistant** opens Android's Default apps. Choose CabAsk as the digital assistant app, and holding Home (or your phone's assistant gesture or button) opens it, listening straight away.

## Keys

| | |
|---|---|
| **Enter** | asked |
| **Ctrl+Space** | speak |
| **Escape** | the settings or the typing closed, or listening stopped |

## Not yet

- On a phone, CabLife's calendar belongs to CabLife alone, so an event asked for becomes a reminder (an alarm) instead, and "what's on" can't be answered.
- Answers aren't said aloud on the desktop. That's left out for now and can be added later.

## Building it

```sh
make                # cabask
make test           # its tests (tests/run.sh)
sudo make install   # with a .desktop file (sudo make uninstall takes it out again)
```

It needs Cabby 1.132.0 or newer (`speech.start_hearing`, `--app-assist`), built with its gui and sound libraries.

### On Android

`make apk` makes `cabask.apk`. CI builds it and runs it in Android's emulator.
