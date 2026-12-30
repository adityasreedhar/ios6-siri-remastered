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

## Or let your AI do it

Paste this into the AI you use. One that can run commands on the computer does the setup for you; any other talks you through it.

<details>
<summary><b>Show the text to paste</b></summary>

```text
Help me set up the home server for "iOS 6 Siri Remastered", a tweak that makes
Siri work again on a jailbroken iPhone, iPad or iPod touch with iOS 6. The
device sends what I say to a small server on a computer in my home, and that
server answers. This computer is going to be the server.

HOW TO WORK
- If you can run commands on this computer, run them, and tell me in plain words
  what each one does first. If you can't, give me one step at a time and wait
  for what I paste back.
- Assume I have never used a terminal.
- Ask me before you install, remove or change anything. Never ask me for a
  password: if one is needed, have me type it in my own terminal.
- Show me the real error when something fails. Don't guess.

1. LOOK AT THE COMPUTER
   It has to be a Mac with Apple silicon and macOS 14 or newer, or Linux, with
   8 GB of memory (16 is better) and 8 GB free (12 if it has 24 GB of memory or
   an 8 GB NVIDIA card, because it then gets a bigger model).
   For Windows, an Intel Mac or a NAS, stop here and follow this instead:
   http://repo.theadipost.com/setup/ios6-siri-remastered-docker.html

2. ASK ME TWO THINGS
   My city, for the weather, and Fahrenheit or Celsius.

3. INSTALL IT
   Let me read the script first if I want to. Then run:
       curl -fsSL https://raw.githubusercontent.com/adityasreedhar/ios6-siri-remastered/main/install.sh | bash
   It downloads about 4 GB (8 with the bigger model), so give it time. It puts
   everything in ~/siri-server and starts by itself at login. If the download
   stops, run the same line again.
   On Linux it also runs Ollama's own installer, which may want my password. If
   you can't answer that, have me run the line in my own terminal.
   In a terminal it asks me the two questions itself. If you ran it and it didn't
   ask, put my answers in ~/siri-server/settings.env, one line each and only once:
       DEFAULT_LOCATION='My City, State or Country'
       DEFAULT_UNITS=imperial        (or metric)
   and restart it:
       ~/siri-server/siri stop
       ~/siri-server/siri start

4. CHECK IT, AND SHOW ME WHAT CAME BACK
       curl http://localhost:8807/healthz
   "serving":true means it is ready. Give it two minutes after a start.
       curl "http://localhost:8807/debug?q=what+is+the+weather"
   "speak" is what Siri would say. It should be about my city.

5. TELL ME TO FINISH ON THE DEVICE
   In Cydia, add repo.theadipost.com and install iOS 6 Siri Remastered. Then open
   Settings, Siri Remastered, tap Find My Server, hold the Home button and ask.

IF THE DEVICE CAN'T FIND THE SERVER
- Both have to be on the same network, not a guest one.
- On a Mac, System Settings, Network, Firewall must not block incoming
  connections. On Linux with ufw: sudo ufw allow 8807/tcp
- http://localhost:8807 shows the address to type into Settings by hand.
- ~/siri-server/siri log shows what the server is doing.

RULES
- The server has no password. Never open port 8807 to the internet: no port
  forwarding and no public tunnel.
- Films and WolframAlpha each need a free key, which I can add later at
  http://localhost:8807. Don't send me to sign up for anything.
- To remove it all: ~/siri-server/siri uninstall
```

</details>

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
