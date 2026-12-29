// The template thumbnail for Typst Universe: the logo on a 3:2 page.
// `just generate --images` renders it to assets/thumbnail.png (1800 x 1200 px).
#set page(width: 900pt, height: 600pt, margin: 60pt, fill: white)

#align(center + horizon, image("../assets/logo.svg", width: 100%))
