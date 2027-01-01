# Plex desktop player settings

`mpv.conf` holds the player settings for the Plex desktop app (flatpak `tv.plex.PlexDesktop`) on the Media Server.
This is a copy: the app reads the live file below, and nothing syncs the two.

- **`hwdec-codecs`**: leaves out VC-1, which shows a solid green picture through NVIDIA VA-API. VC-1 plays on the CPU instead.
- **`af`**: evens out the volume. It mixes surround sound down to stereo with extra weight on the dialogue channel,
  lifts quiet scenes, and limits peaks so loud scenes don't clip. Delete the line to turn it off.
  It always outputs stereo, so remove it if the machine gets surround speakers.

## Restore

Install the Plex app and open it once, then run this from the repository root. It overwrites the live file.

```bash
cp media-server/plex-desktop/mpv.conf ~/.var/app/tv.plex.PlexDesktop/data/plex/mpv.conf
```

The app reads the file each time a video starts, so restart whatever is playing.
After changing the live file, copy it back here and commit it.
