// Reveal.js setup for the DATAImmo deck.
// Classic script on purpose (no type="module"): the deck must also work
// opened straight from the file system, for the ?print-pdf export.
Reveal.initialize({
  hash: true,
  transition: "fade",
  backgroundTransition: "fade",
  controls: true,
  controlsTutorial: false,
  controlsBackArrows: "faded",
  progress: false,
  slideNumber: false,
  // every slide is a full 1280x720 canvas: no vertical centring and no
  // margin, so the composition is the same in the browser and in the PDF
  center: false,
  width: 1280,
  height: 720,
  margin: 0,
  navigationMode: "linear",
  plugins: [RevealNotes]
});
