# Stream Deck plugin

Keys for states, showing and hiding layers, throwing items, pausing throws,
muting the microphone and face tracking. Needs Stream Deck 7.1 or later.

1. Download `PNGTuber-Rejig.streamDeckPlugin` from the releases and double-click it.
2. In Rejig, open the WebSocket tab and start the server.
3. Drag a PNGTuber Rejig key onto the deck and pick the state or layer.

A Change state key switches to its state, and a second press goes back to
state 1. It turns green and reads ON while its state is showing.

`test_plugin.js` runs the plugin against a stand-in Stream Deck.
