class MapStyles {
  MapStyles._(); // private constructor

  static const String dark = '''
[
  {
    "elementType": "geometry",
    "stylers": [
      { "color": "#0b0d10" }
    ]
  },
  {
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#9aa0a6" }
    ]
  },
  {
    "elementType": "labels.text.stroke",
    "stylers": [
      { "color": "#0b0d10" }
    ]
  },

  {
    "featureType": "administrative",
    "elementType": "geometry.stroke",
    "stylers": [
      { "color": "#2a2d33" }
    ]
  },

  {
    "featureType": "landscape",
    "elementType": "geometry",
    "stylers": [
      { "color": "#0f1115" }
    ]
  },

  {
    "featureType": "poi",
    "elementType": "geometry",
    "stylers": [
      { "color": "#12151a" }
    ]
  },
  {
    "featureType": "poi",
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#7f8691" }
    ]
  },

  {
    "featureType": "road",
    "elementType": "geometry",
    "stylers": [
      { "color": "#1a1e24" }
    ]
  },
  {
    "featureType": "road",
    "elementType": "geometry.stroke",
    "stylers": [
      { "color": "#232832" }
    ]
  },
  {
    "featureType": "road",
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#8a9099" }
    ]
  },

  {
    "featureType": "transit",
    "elementType": "geometry",
    "stylers": [
      { "color": "#151820" }
    ]
  },

  {
    "featureType": "water",
    "elementType": "geometry",
    "stylers": [
      { "color": "#05070a" }
    ]
  },
  {
    "featureType": "water",
    "elementType": "labels.text.fill",
    "stylers": [
      { "color": "#5e646d" }
    ]
  }
]
''';
}
