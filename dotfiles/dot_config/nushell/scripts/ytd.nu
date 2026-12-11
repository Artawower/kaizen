export def main [link: string, folder: string = "~/Music/"] {
  yt-dlp -x ($link) --audio-format mp3 -P ($folder | path expand)
}
