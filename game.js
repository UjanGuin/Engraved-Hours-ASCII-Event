const select = (selector) => document.querySelector(selector);
for (const dialog of document.querySelectorAll("dialog")) {
  const close = document.createElement("button");
  close.textContent = "×";
  close.className = "close";
  close.setAttribute("aria-label", "Close");
  close.onclick = () => dialog.close();
  dialog.append(close);
  dialog.onclick = (event) => {
    if (event.target === dialog && !dialog.matches(":hover")) dialog.close();
  };
}
document.querySelectorAll("[data-get]").forEach((button) => {
  button.onclick = () => select("#get").showModal();
});
select("#controls").onclick = () => select("#keys").showModal();

const gallery = select("#gallery");
const shots = [
  ["new-close", "Practice"],
  ["story-king", "The Demon King"],
  ["new-title", "Title screen"],
];
let current = 0;
function showShot(index) {
  current = (index + shots.length) % shots.length;
  const [file, label] = shots[current];
  select("#gallery img").src = file + ".webp";
  select("#gallery img").alt = label;
  select("output").textContent =
    label + " · " + (current + 1) + " / " + shots.length;
  if (!gallery.open) gallery.showModal();
}
select("#view").onclick = () => showShot(0);
document
  .querySelectorAll(".frame")
  .forEach((button, index) => (button.onclick = () => showShot(index)));
select("#gallery .row button:first-child").onclick = () =>
  showShot(current - 1);
select("#gallery .row button:last-child").onclick = () => showShot(current + 1);
gallery.onkeydown = (event) => {
  if (event.key === "ArrowRight") showShot(current + 1);
  if (event.key === "ArrowLeft") showShot(current - 1);
};

for (let i = 0; i < 17; i++) {
  const leaf = document.createElement("b");
  leaf.style.left = 38 + Math.random() * 78 + "%";
  leaf.style.animationDuration = 10 + Math.random() * 14 + "s";
  leaf.style.animationDelay = -Math.random() * 24 + "s";
  leaf.style.opacity = 0.25 + Math.random() * 0.6;
  select(".wind").append(leaf);
}

const sound = select("#sound");
let audio, timer;
function chime() {
  const time = audio.currentTime;
  const note = [146.83, 220, 293.66, 329.63, 440][
    Math.floor(Math.random() * 5)
  ];
  for (const harmonic of [1, 2, 3]) {
    const wave = audio.createOscillator();
    wave.frequency.value = note * harmonic;
    const envelope = audio.createGain();
    envelope.gain.setValueAtTime(0, time);
    envelope.gain.linearRampToValueAtTime(0.062 / harmonic, time + 0.15);
    envelope.gain.exponentialRampToValueAtTime(0.0001, time + 7);
    wave.connect(envelope).connect(audio.destination);
    wave.start();
    wave.stop(time + 7);
  }
}
sound.onclick = () => {
  if (audio) {
    clearInterval(timer);
    audio.close();
    audio = null;
  } else {
    audio = new AudioContext();
    chime();
    timer = setInterval(chime, 2600);
  }
  sound.lastChild.textContent = audio ? "Sound on" : "Sound off";
  sound.setAttribute("aria-pressed", String(Boolean(audio)));
};
