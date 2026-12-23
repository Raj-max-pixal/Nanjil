// The city-builder look: flat bright ground, outlined roads, blocky coloured buildings.
window.PIXEL_STYLE = (function () {
  var omt = function (id, type, layer, extra) { return Object.assign({ id: id, type: type, source: 'omt', 'source-layer': layer }, extra); };
  var cls = function (list) { return ['match', ['get', 'class'], list, true, false]; };
  var big = cls(['motorway', 'trunk', 'primary']), mid = cls(['secondary', 'tertiary']);
  var small = cls(['minor', 'service', 'track']);
  var width = function (a, b) { return ['interpolate', ['exponential', 1.6], ['zoom'], 12, a, 18, b]; };
  var road = function (id, filter, color, a, b) {
    return omt(id, 'line', 'transportation', { filter: filter, layout: { 'line-cap': 'square' }, paint: { 'line-color': color, 'line-width': width(a, b) } });
  };
  var all = cls(['motorway', 'trunk', 'primary', 'secondary', 'tertiary', 'minor', 'service', 'track']);
  return {
    version: 8,
    glyphs: 'https://tiles.openfreemap.org/fonts/{fontstack}/{range}.pbf',
    sources: { omt: { type: 'vector', url: 'https://tiles.openfreemap.org/planet' } },
    light: { anchor: 'viewport', position: [1.3, 210, 40], intensity: 0.45 },
    layers: [
      { id: 'ground', type: 'background', paint: { 'background-color': '#8fbf4f' } },
      omt('farm', 'fill', 'landcover', { filter: cls(['farmland']), paint: { 'fill-color': '#b9cf5a' } }),
      omt('wood', 'fill', 'landcover', { filter: cls(['wood']), paint: { 'fill-color': '#3f8a3a' } }),
      omt('sand', 'fill', 'landcover', { filter: cls(['sand']), paint: { 'fill-color': '#ecd590' } }),
      omt('town', 'fill', 'landuse', { filter: cls(['residential', 'commercial', 'retail']), paint: { 'fill-color': '#d9c9a3' } }),
      omt('park', 'fill', 'park', { paint: { 'fill-color': '#5fae45' } }),
      omt('water', 'fill', 'water', { paint: { 'fill-color': '#3a86c8', 'fill-outline-color': '#cfeaff' } }),
      omt('river', 'line', 'waterway', { paint: { 'line-color': '#3a86c8', 'line-width': width(1, 8) } }),
      road('edge', all, '#4a4a55', 1.5, 34),
      road('lane', small, '#b9b6ae', 0.6, 20),
      road('street', mid, '#8d8b91', 1, 26),
      road('highway', big, '#f2b13c', 1.4, 28),
      road('rail', cls(['rail']), '#4a3b32', 1, 6),
      omt('blocks', 'fill-extrusion', 'building', {
        minzoom: 13,
        paint: {
          'fill-extrusion-color': ['match', ['%', ['to-number', ['id'], 0], 6], 0, '#e8765a', 1, '#f4d27a', 2, '#7fc4c9', 3, '#f6efe0', 4, '#d98fb0', '#b9a3e0'],
          'fill-extrusion-height': ['*', ['coalesce', ['get', 'render_height'], 6], 1.7],
          'fill-extrusion-base': ['coalesce', ['get', 'render_min_height'], 0]
        }
      }),
      omt('roadname', 'symbol', 'transportation_name', {
        minzoom: 15,
        layout: { 'symbol-placement': 'line', 'text-field': ['coalesce', ['get', 'name:latin'], ['get', 'name']], 'text-font': ['Noto Sans Bold'], 'text-size': 13 },
        paint: { 'text-color': '#1c1f2b', 'text-halo-color': '#fff8e7', 'text-halo-width': 2 }
      })
    ]
  };
})();
