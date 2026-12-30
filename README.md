# iOS 6 Siri Remastered

Apple switched off the service iOS 6's Siri used to ask. This lets a computer in your home answer instead, and the answers come back in Apple's own cards from 2012.

## Set it up

**1. On your iPad, iPhone or iPod.** In Cydia, add `repo.theadipost.com` as a source and install **iOS 6 Siri Remastered**.

**2. On your computer.** Open Terminal, paste this line and press Return:

```sh
curl -fsSL https://raw.githubusercontent.com/adityasreedhar/ios6-siri-remastered/main/install.sh | bash
```

It asks for your city, and Fahrenheit or Celsius. Then it downloads about 4 GB and starts. If your Mac asks about incoming connections, click **Allow**: that is your iPad.

**3. Back on your iPad, iPhone or iPod.** Open **Settings**, then **Siri Remastered**, and tap **Find My Server**. Hold the Home button and ask something.

## What you need

| | |
|---|---|
| Device | iOS 6, jailbroken, with Siri: iPhone 4S or 5, iPad 3, 4 or mini, iPod touch 5 |
| Computer | A Mac with Apple silicon and macOS 14 or newer, or Linux |
| Memory | 8 GB. 16 GB is better |
| Free space | 8 GB |
| Network | The same one for both |

Tested on an iPad 4, an iPad mini and an iPod touch 5, all with iOS 6.1.3.

## Afterwards

Siri answers while the computer is awake. It starts by itself when you log in.

| | |
|---|---|
| Change the city, units or model, or add the free keys for films and WolframAlpha | `http://localhost:8807` on the computer |
| Update | Paste the line from step 2 again |
| Turn it off, and on | `~/siri-server/siri stop`, `~/siri-server/siri start` |
| See what it is doing | `~/siri-server/siri log` |
| Remove it | `~/siri-server/siri uninstall` |

On Linux it uses [Ollama](https://ollama.com), which has its own installer and stays when you remove Siri.

## Other computers

For Windows, an older Mac, a NAS or a Raspberry Pi, there is [a longer way with Docker](http://repo.theadipost.com/setup/ios6-siri-remastered-docker.html).

## Privacy

Your voice goes to your own computer and no further. To answer, the computer looks things up where it has to: the forecast at Open-Meteo, scores at ESPN, share prices at Yahoo, places at OpenStreetMap, headlines at Google News, and the rest at Wikipedia and DuckDuckGo. The server has no password, so keep it on your home network and never open port 8807 to the internet.

## Something wrong?

Open an [issue](../../issues/new/choose) with your device, your iOS version and what happened. Please leave out your server's address and any keys.
