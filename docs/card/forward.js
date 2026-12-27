// On the releases site only (../publish.sh): the card page has moved to a host name of its own, and
// the links sent before lead there. The card is in the fragment, which goes along in the browser and
// is sent to neither host.
location.replace("https://card.nordhavn.info/card/" + location.hash);
