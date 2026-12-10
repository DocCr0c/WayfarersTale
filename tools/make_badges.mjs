#!/usr/bin/env node
// Draws the achievement badges as 128x128 textures: WayfarersTale/Media/Achievements/<id>.tga.
// Own artwork (red wax seal like the addon icon; ribbon colour = category, tier = finish), no game graphics.
// The design canvas is https://claude.ai/artifact/DUfwsXEQT2ZRfiegBepvcc. Needs Node and Playwright with
// Chromium (not part of the build or CI; the textures are committed):
//
//   node tools/make_badges.mjs
import { createRequire } from "node:module";
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const { chromium } = createRequire(import.meta.url)("playwright");
const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const OUT = join(ROOT, "WayfarersTale", "Media", "Achievements");
const SIZE = 128;

// The badge geometry and icons, the same code as on the design canvas.
function shapes() {
  var d = '';
  for (var i = 0; i <= 144; i++) {
    var t = i / 144 * Math.PI * 2;
    var r = 48.5 + 1.1 * Math.sin(11 * t + 0.4) + 1.7 * Math.sin(5 * t + 1.1) + 0.9 * Math.sin(17 * t + 2.3) + 0.6 * Math.sin(3 * t);
    var x = 60 + r * Math.cos(t), y = 62 + r * Math.sin(t);
    d += (i ? 'L' : 'M') + x.toFixed(2) + ' ' + y.toFixed(2);
  }
  var seal = d + 'Z';
  var rim = '';
  for (var j = 0; j <= 144; j++) {
    var t2 = j / 144 * Math.PI * 2;
    var r2 = 50.3 + 1.1 * Math.sin(11 * t2 + 0.4) + 1.7 * Math.sin(5 * t2 + 1.1) + 0.9 * Math.sin(17 * t2 + 2.3) + 0.6 * Math.sin(3 * t2);
    rim += (j ? 'L' : 'M') + (60 + r2 * Math.cos(t2)).toFixed(2) + ' ' + (63.2 + r2 * Math.sin(t2)).toFixed(2);
  }
  rim += 'Z';
  var leaf = function (deg, rad, len, wid, tilt, dx, dy) {
    var a = deg * Math.PI / 180, px = 60 + rad * Math.cos(a) + dx, py = 62 + rad * Math.sin(a) + dy;
    var ta = a + Math.PI / 2 + tilt, ux = Math.cos(ta) * len / 2, uy = Math.sin(ta) * len / 2;
    var nx = -Math.sin(ta) * wid, ny = Math.cos(ta) * wid, f = function (v) { return v.toFixed(2); };
    return 'M' + f(px - ux) + ' ' + f(py - uy) + 'Q' + f(px + nx) + ' ' + f(py + ny) + ' ' + f(px + ux) + ' ' + f(py + uy) + 'Q' + f(px - nx) + ' ' + f(py - ny) + ' ' + f(px - ux) + ' ' + f(py - uy) + 'Z';
  };
  var laurel = '', laurelHi = '';
  for (var k = 0; k < 9; k++) {
    var degL = 104 + k * 15.5, degR = 76 - k * 15.5;
    [[degL, 1], [degR, -1]].forEach(function (pair) {
      var dg = pair[0], side = pair[1];
      laurel += leaf(dg, 33.6, 8.4, 2.5, side * 0.55, 0, 0) + leaf(dg + side * 7, 29.2, 7.2, 2.2, -side * 0.55, 0, 0);
      laurelHi += leaf(dg, 33.6, 8.4, 2.5, side * 0.55, -0.45, -0.45) + leaf(dg + side * 7, 29.2, 7.2, 2.2, -side * 0.55, -0.45, -0.45);
    });
  }
  var c = function (cx, cy, r) { return 'M' + (cx - r) + ' ' + cy + 'a' + r + ' ' + r + ' 0 1 0 ' + (2 * r) + ' 0a' + r + ' ' + r + ' 0 1 0 ' + (-2 * r) + ' 0'; };
  var BOOK = 'M3 6c3-1.2 6-1 9 1v12c-3-2-6-2.2-9-1z M21 6c-3-1.2-6-1-9 1v12c3-2 6-2.2 9-1z';
  var I = {
    page: 'M7 3h7l4 4v14H7z M14 3v4h4 M10 12h5 M10 15h5 M10 18h3',
    closed: 'M5 5a2 2 0 0 1 2-2h11v15H7a2 2 0 0 0-2 2z M5 20a2 2 0 0 0 2 1h11v-3 M9 7h6',
    quill: 'M20 3C13 4 8 9 6 18 M20 3c0 6-4 11-11 12 M6 18l-2 3 M11 9l3 1',
    flag: 'M6 21V3 M6 4h12l-2.5 4L18 12H6',
    scroll: 'M7 5h11v12a3 3 0 0 1-3 3H6 M7 5a2 2 0 1 0-2 2h2 M6 20a3 3 0 0 0 3-3h9 M10 9h5 M10 12h5',
    map: 'M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2z M9 4v14 M15 6v14',
    key: c(8, 8, 4) + ' M11 11l9 9 M17 17l2-2 M14.5 14.5l2-2',
    roadSun: 'M5 21l5-9 M19 21l-5-9 M2 12h20 M12 21v-2 M12 17v-2 M8 12a4 4 0 0 1 8 0 M12 5v1.5 M7 7l1 1 M17 7l-1 1',
    roadTower: 'M3 21l4-8 M13 21l-4-8 M2 13h20 M16 13V6h4v7 M16 6V4.5h1.3V6h1.4V4.5H20V6 M8 21v-1.5 M8 18v-1.5',
    ship: 'M3 17h18l-3 4H6z M12 3v14 M12 4l7 11h-7 M12 7l-5 8h5',
    boot: 'M8 3h5v9l6 3a2 2 0 0 1 1 2v3H6V3 M6 17h14',
    globe: c(12, 12, 9) + ' M3 12h18 M12 3c3.5 3 3.5 15 0 18 M12 3c-3.5 3-3.5 15 0 18',
    compass: 'M12 2l2.5 7.5L22 12l-7.5 2.5L12 22l-2.5-7.5L2 12l7.5-2.5z M12 9v6 M9 12h6',
    thread: 'M4 20c3-7 12-1 15-13 M17 3l4 4 M15 5c-3 0-4 3-2 5',
    chain: 'M9 15l6-6 M8 11l-2 2a3.2 3.2 0 0 0 4.5 4.5l2-2 M12 8l2-2a3.2 3.2 0 0 1 4.5 4.5l-2 2',
    peak: 'M2 21l7-12 4 6 2.5-3.5L22 21z M9 9V3l4.5 1.5L9 6',
    torch: 'M10 22h4l1-9H9z M12 13c-3-2-2.5-5.5 0-9 2.5 3.5 3 7 0 9 M8 13h8',
    arch: 'M5 21V10a7 7 0 0 1 14 0v11 M9 21v-8a3 3 0 0 1 6 0v8 M3 21h18',
    crown: 'M4 18h16 M4 18L3 7l5 4 4-7 4 7 5-4-1 11 M5 21h14',
    pair: c(8, 7, 2.6) + ' ' + c(16, 7, 2.6) + ' M3 20c0-4 2-7.5 5-7.5s5 3.5 5 7.5 M11 20c0-4 2-7.5 5-7.5s5 3.5 5 7.5',
    fire: 'M4 21l16-4 M4 17l16 4 M12 15c-3.5-2-3.5-6 0-11 3.5 4 3.5 9 0 11',
    rings: c(9, 12, 5.5) + ' ' + c(15, 12, 5.5),
    star: 'M12 3l2.6 5.4 5.9.8-4.3 4.1 1 5.8L12 16.3l-5.2 2.8 1-5.8L3.5 9.2l5.9-.8z',
    moon: 'M19 14.5A8 8 0 1 1 9.5 5a6.2 6.2 0 0 0 9.5 9.5z M18 3v4 M16 5h4'
  };
  var f2 = function (v) { return v.toFixed(2); };
  var rays = '';
  for (var q = 0; q < 36; q++) {
    var ra = q / 36 * Math.PI * 2 - Math.PI / 2, w = 0.05, r1 = 47, r2 = q % 2 ? 56 : 61;
    rays += 'M' + f2(60 + r1 * Math.cos(ra - w)) + ' ' + f2(62 + r1 * Math.sin(ra - w)) + 'L' + f2(60 + r2 * Math.cos(ra)) + ' ' + f2(62 + r2 * Math.sin(ra)) + 'L' + f2(60 + r1 * Math.cos(ra + w)) + ' ' + f2(62 + r1 * Math.sin(ra + w)) + 'Z';
  }
  var rays2 = '';
  for (var q2 = 0; q2 < 24; q2++) {
    var rb = (q2 + 0.5) / 24 * Math.PI * 2 - Math.PI / 2, wb = 0.07, rr2 = q2 % 2 ? 66 : 74;
    rays2 += 'M' + f2(60 + 50 * Math.cos(rb - wb)) + ' ' + f2(62 + 50 * Math.sin(rb - wb)) + 'L' + f2(60 + rr2 * Math.cos(rb)) + ' ' + f2(62 + rr2 * Math.sin(rb)) + 'L' + f2(60 + 50 * Math.cos(rb + wb)) + ' ' + f2(62 + 50 * Math.sin(rb + wb)) + 'Z';
  }
  var scallop = function (base, amp, count) {
    var out = '';
    for (var u = 0; u <= 240; u++) {
      var tu = u / 240 * Math.PI * 2, ru = base + amp * Math.abs(Math.sin(count / 2 * tu));
      out += (u ? 'L' : 'M') + f2(60 + ru * Math.cos(tu)) + ' ' + f2(62 + ru * Math.sin(tu));
    }
    return out + 'Z';
  };
  var rosette = scallop(51, 4.5, 28), rosetteIn = scallop(49.5, 3.5, 28);
  var spark = function (x, y, r) { return 'M' + x + ' ' + (y - r) + 'L' + (x + r * 0.25) + ' ' + (y - r * 0.25) + 'L' + (x + r) + ' ' + y + 'L' + (x + r * 0.25) + ' ' + (y + r * 0.25) + 'L' + x + ' ' + (y + r) + 'L' + (x - r * 0.25) + ' ' + (y + r * 0.25) + 'L' + (x - r) + ' ' + y + 'L' + (x - r * 0.25) + ' ' + (y - r * 0.25) + 'Z'; };
  var sparkles = spark(10, 20, 4) + spark(110, 26, 3.4) + spark(6, 100, 3) + spark(114, 96, 3.8) + spark(84, 6, 2.6) + spark(30, 8, 2.2);
  var studs = '';
  for (var s2 = 0; s2 < 12; s2++) {
    var sa = (s2 * 30 + 15) * Math.PI / 180;
    studs += c(+(60 + 41 * Math.cos(sa)).toFixed(2), +(62 + 41 * Math.sin(sa)).toFixed(2), 1.7) + ' ';
  }
  var TIER = [null,
    { tier: 'Gewöhnlich', tierColor: '#6b5236', t2: 0, t3: 0, t4: 0, gem: 0, t12: 1, ink: '#540c08', hi: '#f39a88', hiX: 59.5, hiY: 80.5 },
    { tier: 'Selten', tierColor: '#7a5a14', t2: 1, t3: 0, t4: 0, gem: 0, t12: 1, ink: '#3e0704', hi: '#f6c46a', hiX: 59.5, hiY: 80.5 },
    { tier: 'Legendär', tierColor: '#6a2a8a', t2: 1, t3: 1, t4: 0, gem: 1, t12: 0, ink: 'url(#wtGold)', hi: '#2a0302', hiX: 60.6, hiY: 81.6 },
    { tier: 'Mythisch', tierColor: '#a3341c', t2: 1, t3: 1, t4: 1, gem: 0, t12: 0, ink: 'url(#wtGold)', hi: '#2a0302', hiX: 60.6, hiY: 81.6, w: 300, h: 375, fw: '360px' }];
  var shared = { seal: seal, rim: rim, laurel: laurel, laurelHi: laurelHi, rays: rays, studs: studs, rays2: rays2, rosette: rosette, rosetteIn: rosetteIn, sparkles: sparkles, w: 168, h: 210, fw: '176px' };
  var big = { iconT: 'translate(43.2 45.2) scale(1.4)', num: '', numSize: 20 };
  var small = { iconT: 'translate(51.6 37.5) scale(0.7)', icon: BOOK };
  var hiFor = function (o, t) { var m = o.iconT.match(/translate\(([\d.]+) ([\d.]+)\) (scale\([\d.]+\))/); var dd = t >= 3 ? 0.6 : -0.5; return 'translate(' + (+m[1] + dd) + ' ' + (+m[2] + dd) + ') ' + m[3]; };
  var b = function (t, de, en, cond, icon) { var o = Object.assign({}, shared, big, TIER[t], { de: de, en: en, cond: cond, icon: icon }); o.hiT = hiFor(o, t); return o; };
  var n = function (t, de, en, cond, num) { var o = Object.assign({}, shared, small, TIER[t], { de: de, en: en, cond: cond, num: num, numSize: num.length > 3 ? 17 : 21 }); o.hiT = hiFor(o, t); return o; };
  
  return { shared, big, small, TIER, I, hiFor };
}

const COLORS = { beginnings: "#2f5b3a", route: "#2b6662", tales: "#2c4868", regions: "#85571c", special: "#2a2420",
  world: "#56376a", chains: "#6e4a2c", dungeons: "#3b4250", companions: "#5c6a29", completion: "#3a1f4a" };

// id, category, tier, icon name or number (as in WayfarersTale/Achievements.lua).
const BADGES = [
  ["first_page", "beginnings", 1, "page"], ["chapter_closes", "beginnings", 1, "closed"],
  ["diarist", "beginnings", 1, "quill"], ["route_horde", "route", 3, "roadSun"],
  ["route_alliance", "route", 3, "roadTower"], ["new_shores", "route", 2, "ship"],
  ["tales_10", "tales", 1, "10"], ["tales_50", "tales", 1, "50"], ["tales_100", "tales", 2, "100"],
  ["tales_250", "tales", 2, "250"], ["tales_1000", "tales", 3, "1000"], ["tales_1500", "tales", 3, "1500"],
  ["first_chapter", "regions", 1, "flag"], ["chronicler", "regions", 1, "scroll"],
  ["cartographer", "regions", 2, "map"], ["keeper", "regions", 3, "key"],
  ["calling", "special", 2, "star"], ["night_watch", "special", 1, "moon"],
  ["traveller", "world", 1, "boot"], ["worldwalker", "world", 2, "globe"], ["every_road", "world", 3, "compass"],
  ["common_thread", "chains", 1, "thread"], ["chain_reader", "chains", 2, "chain"], ["long_road", "chains", 2, "peak"],
  ["into_depths", "dungeons", 1, "torch"], ["vault_chronicler", "dungeons", 2, "arch"],
  ["raid_sagas", "dungeons", 2, "crown"], ["together", "companions", 1, "pair"],
  ["companions", "companions", 2, "fire"], ["kindred", "companions", 2, "rings"],
  ["wayfarers_tale", "completion", 4, "tome"],
];
// Square crops: the rarer the badge, the more of its rays and ribbons need room.
const VIEWBOX = { 1: "-17 -2 154 154", 2: "-17 -2 154 154", 3: "-20 -9 160 160", 4: "-23 -12 166 166" };

const TEMPLATE = "              <svg xmlns=\"http://www.w3.org/2000/svg\" width=\"{{b.size}}\" height=\"{{b.size}}\" viewBox=\"{{b.viewBox}}\"><defs><radialGradient id=\"wtSeal\" cx=\"0.38\" cy=\"0.32\" r=\"0.8\"><stop offset=\"0\" stop-color=\"#da5243\"></stop><stop offset=\"0.5\" stop-color=\"#ad2b20\"></stop><stop offset=\"1\" stop-color=\"#6e120e\"></stop></radialGradient><radialGradient id=\"wtPress\" cx=\"0.5\" cy=\"0.5\" r=\"0.5\"><stop offset=\"0.72\" stop-color=\"#3a0503\" stop-opacity=\"0\"></stop><stop offset=\"1\" stop-color=\"#3a0503\" stop-opacity=\"0.45\"></stop></radialGradient><radialGradient id=\"wtGlow\" cx=\"0.5\" cy=\"0.5\" r=\"0.5\"><stop offset=\"0.55\" stop-color=\"#ffd76a\" stop-opacity=\"0.75\"></stop><stop offset=\"1\" stop-color=\"#ffd76a\" stop-opacity=\"0\"></stop></radialGradient><linearGradient id=\"wtGold\" x1=\"0\" y1=\"0\" x2=\"1\" y2=\"1\"><stop offset=\"0\" stop-color=\"#fbe6a0\"></stop><stop offset=\"0.45\" stop-color=\"#d4aa4c\"></stop><stop offset=\"1\" stop-color=\"#8a6420\"></stop></linearGradient><linearGradient id=\"wtGem\" x1=\"0\" y1=\"0\" x2=\"1\" y2=\"1\"><stop offset=\"0\" stop-color=\"#b9f0ff\"></stop><stop offset=\"0.5\" stop-color=\"#2f8fc4\"></stop><stop offset=\"1\" stop-color=\"#173f75\"></stop></linearGradient><filter id=\"wtGrain\" x=\"0\" y=\"0\" width=\"100%\" height=\"100%\"><feTurbulence type=\"fractalNoise\" baseFrequency=\"1.6\" numOctaves=\"2\" seed=\"7\"></feTurbulence><feColorMatrix values=\"0 0 0 0 0.2  0 0 0 0 0.02  0 0 0 0 0.01  0 0 0 0.9 -0.35\"></feColorMatrix><feComposite in2=\"SourceGraphic\" operator=\"in\"></feComposite></filter><radialGradient id=\"wtMyth\" cx=\"0.5\" cy=\"0.5\" r=\"0.5\"><stop offset=\"0.35\" stop-color=\"#e2b8ff\" stop-opacity=\"0.85\"></stop><stop offset=\"0.7\" stop-color=\"#9b5bd6\" stop-opacity=\"0.35\"></stop><stop offset=\"1\" stop-color=\"#9b5bd6\" stop-opacity=\"0\"></stop></radialGradient><radialGradient id=\"wtEm\" cx=\"0.35\" cy=\"0.3\" r=\"0.8\"><stop offset=\"0\" stop-color=\"#c8ffd8\"></stop><stop offset=\"0.5\" stop-color=\"#1f9a5a\"></stop><stop offset=\"1\" stop-color=\"#0b4a2a\"></stop></radialGradient><radialGradient id=\"wtAm\" cx=\"0.35\" cy=\"0.3\" r=\"0.8\"><stop offset=\"0\" stop-color=\"#f2d6ff\"></stop><stop offset=\"0.5\" stop-color=\"#8a3fc4\"></stop><stop offset=\"1\" stop-color=\"#3f1466\"></stop></radialGradient><radialGradient id=\"wtTo\" cx=\"0.35\" cy=\"0.3\" r=\"0.8\"><stop offset=\"0\" stop-color=\"#fff2c8\"></stop><stop offset=\"0.5\" stop-color=\"#e09a1c\"></stop><stop offset=\"1\" stop-color=\"#7a4608\"></stop></radialGradient><filter id=\"wtSoft\"><feGaussianBlur stdDeviation=\"2.4\"></feGaussianBlur></filter></defs><g opacity=\"{{b.t4}}\"><circle cx=\"60\" cy=\"62\" r=\"80\" fill=\"url(#wtMyth)\"></circle><path d=\"{{b.rays2}}\" fill=\"url(#wtGold)\" stroke=\"#7a5418\" stroke-width=\"0.4\"></path><path d=\"M43 92L18 136l9-2.5 3.5 9L48 98z\" fill=\"{{b.color}}\" stroke=\"url(#wtGold)\" stroke-width=\"1.3\" stroke-linejoin=\"round\"></path><path d=\"M77 92l25 44-9-2.5-3.5 9L72 98z\" fill=\"{{b.color}}\" stroke=\"url(#wtGold)\" stroke-width=\"1.3\" stroke-linejoin=\"round\"></path><path d=\"M20.5 134l-2 4 M100 134l2 4 M28 136l-1 4.5 M92 136l1 4.5\" stroke=\"url(#wtGold)\" stroke-width=\"1.2\"></path></g><g opacity=\"{{b.t3}}\"><circle cx=\"60\" cy=\"62\" r=\"66\" fill=\"url(#wtGlow)\"></circle><path d=\"{{b.rays}}\" fill=\"url(#wtGold)\" stroke=\"#8a6420\" stroke-width=\"0.4\"></path><path d=\"M53.5 94L53.5 150l6.5-6 6.5 6V94z\" fill=\"{{b.color}}\" stroke=\"url(#wtGold)\" stroke-width=\"1.3\" stroke-linejoin=\"round\"></path></g><path d=\"M47 90L34 146l8-6 8 7 10-48z\" fill=\"{{b.color}}\" stroke=\"url(#wtGold)\" stroke-width=\"1.3\" stroke-linejoin=\"round\"></path><path d=\"M73 90l13 56-8-6-8 7-10-48z\" fill=\"{{b.color}}\" stroke=\"url(#wtGold)\" stroke-width=\"1.3\" stroke-linejoin=\"round\"></path><path d=\"M51.5 98L40.5 141 M68.5 98l11 43\" stroke=\"#fff\" stroke-opacity=\"0.22\" stroke-width=\"2.4\" stroke-dasharray=\"2.2 1.8\"></path><path d=\"M47 90l-4 18 12 3 5-12z\" fill=\"#000\" opacity=\"0.25\"></path><path d=\"M73 90l4 18-12 3-5-12z\" fill=\"#000\" opacity=\"0.25\"></path><path d=\"{{b.rosette}}\" fill=\"url(#wtGold)\" stroke=\"#6b4a14\" stroke-width=\"0.6\" opacity=\"{{b.t4}}\"></path><path d=\"{{b.rosetteIn}}\" fill=\"none\" stroke=\"#fff3c4\" stroke-opacity=\"0.6\" stroke-width=\"0.6\" opacity=\"{{b.t4}}\"></path><path d=\"{{b.rim}}\" fill=\"#5a0d09\"></path><path d=\"M96 84c5 0 9 2 9.5 6.5S101 97 97.5 95z\" fill=\"#5a0d09\"></path><path d=\"M95.5 82.5c5 0 8.5 2 9 6.2S100.5 95 97 93z\" fill=\"url(#wtSeal)\"></path><path d=\"{{b.seal}}\" fill=\"url(#wtSeal)\"></path><path d=\"{{b.seal}}\" fill=\"#fff\" filter=\"url(#wtGrain)\" opacity=\"0.5\"></path><circle cx=\"60\" cy=\"62\" r=\"40\" fill=\"url(#wtPress)\"></circle><circle cx=\"60\" cy=\"62\" r=\"40.5\" fill=\"none\" stroke=\"#f08a78\" stroke-opacity=\"0.5\" stroke-width=\"1\" stroke-dasharray=\"40 200\" stroke-dashoffset=\"-95\"></circle><circle cx=\"60\" cy=\"62\" r=\"40\" fill=\"none\" stroke=\"#4e0906\" stroke-width=\"1.4\"></circle><circle cx=\"60\" cy=\"62\" r=\"37.2\" fill=\"none\" stroke=\"#5e0f0b\" stroke-width=\"0.8\" stroke-opacity=\"0.7\"></circle><g opacity=\"{{b.t2}}\"><circle cx=\"60\" cy=\"62\" r=\"41.6\" fill=\"none\" stroke=\"#3a0503\" stroke-width=\"3.2\" stroke-opacity=\"0.5\"></circle><circle cx=\"60\" cy=\"62\" r=\"41\" fill=\"none\" stroke=\"url(#wtGold)\" stroke-width=\"2.4\"></circle><path d=\"{{b.studs}}\" fill=\"url(#wtGold)\" stroke=\"#6b4a14\" stroke-width=\"0.4\"></path></g><path d=\"{{b.laurelHi}}\" fill=\"#ff9f8c\" fill-opacity=\"0.6\"></path><path d=\"{{b.laurel}}\" fill=\"#4a0805\"></path><path d=\"{{b.laurel}}\" fill=\"url(#wtGold)\" opacity=\"{{b.t3}}\"></path><path d=\"M60 22.5l1.3 3.2 3.2 1.3-3.2 1.3-1.3 3.2-1.3-3.2-3.2-1.3 3.2-1.3z\" fill=\"url(#wtGold)\" opacity=\"{{b.t12}}\"></path><g opacity=\"{{b.gem}}\"><circle cx=\"60\" cy=\"21\" r=\"6.4\" fill=\"url(#wtGold)\" stroke=\"#6b4a14\" stroke-width=\"0.5\"></circle><path d=\"M60 16l4.3 2.5v5L60 26l-4.3-2.5v-5z\" fill=\"url(#wtGem)\" stroke=\"#0f2a50\" stroke-width=\"0.4\"></path><path d=\"M60 16l4.3 2.5L60 21l-4.3-2.5z\" fill=\"#e6fbff\" opacity=\"0.65\"></path><path d=\"M60 21v5M55.7 18.5L60 21l4.3-2.5\" stroke=\"#0f2a50\" stroke-width=\"0.3\" fill=\"none\" opacity=\"0.6\"></path></g><g opacity=\"{{b.t4}}\"><path d=\"M46 25L47.5 10l6 6.5L60 5l6.5 11.5 6-6.5L74 25z\" fill=\"url(#wtGold)\" stroke=\"#6b4a14\" stroke-width=\"0.6\" stroke-linejoin=\"round\"></path><path d=\"M46 25h28\" stroke=\"#6b4a14\" stroke-width=\"1.6\"></path><circle cx=\"60\" cy=\"18.5\" r=\"2.6\" fill=\"url(#wtGem)\" stroke=\"#0f2a50\" stroke-width=\"0.3\"></circle><circle cx=\"51\" cy=\"20.5\" r=\"1.6\" fill=\"url(#wtEm)\"></circle><circle cx=\"69\" cy=\"20.5\" r=\"1.6\" fill=\"url(#wtAm)\"></circle><circle cx=\"47.5\" cy=\"10\" r=\"1.3\" fill=\"#fbe6a0\"></circle><circle cx=\"60\" cy=\"5\" r=\"1.4\" fill=\"#fbe6a0\"></circle><circle cx=\"72.5\" cy=\"10\" r=\"1.3\" fill=\"#fbe6a0\"></circle><circle cx=\"24.5\" cy=\"44\" r=\"4.6\" fill=\"url(#wtGold)\" stroke=\"#6b4a14\" stroke-width=\"0.4\"></circle><circle cx=\"24.5\" cy=\"44\" r=\"3\" fill=\"url(#wtEm)\"></circle><circle cx=\"95.5\" cy=\"44\" r=\"4.6\" fill=\"url(#wtGold)\" stroke=\"#6b4a14\" stroke-width=\"0.4\"></circle><circle cx=\"95.5\" cy=\"44\" r=\"3\" fill=\"url(#wtAm)\"></circle><circle cx=\"22\" cy=\"74\" r=\"4.6\" fill=\"url(#wtGold)\" stroke=\"#6b4a14\" stroke-width=\"0.4\"></circle><circle cx=\"22\" cy=\"74\" r=\"3\" fill=\"url(#wtTo)\"></circle><circle cx=\"98\" cy=\"74\" r=\"4.6\" fill=\"url(#wtGold)\" stroke=\"#6b4a14\" stroke-width=\"0.4\"></circle><circle cx=\"98\" cy=\"74\" r=\"3\" fill=\"url(#wtGem)\"></circle><path d=\"{{b.sparkles}}\" fill=\"#fff8dc\"></path></g><circle cx=\"60\" cy=\"62\" r=\"24\" fill=\"#5e0f0b\" fill-opacity=\"0.12\"></circle><g transform=\"{{b.hiT}}\" fill=\"none\" stroke=\"{{b.hi}}\" stroke-opacity=\"0.55\" stroke-width=\"2.8\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"{{b.icon}}\" vector-effect=\"non-scaling-stroke\"></path></g><g transform=\"{{b.iconT}}\" fill=\"none\" stroke=\"{{b.ink}}\" stroke-width=\"2.8\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"{{b.icon}}\" vector-effect=\"non-scaling-stroke\"></path></g><text x=\"{{b.hiX}}\" y=\"{{b.hiY}}\" text-anchor=\"middle\" font-family=\"Georgia, DejaVu Serif, serif\" font-weight=\"700\" font-size=\"{{b.numSize}}\" fill=\"{{b.hi}}\" fill-opacity=\"0.55\">{{b.num}}</text><text x=\"60\" y=\"81\" text-anchor=\"middle\" font-family=\"Georgia, DejaVu Serif, serif\" font-weight=\"700\" font-size=\"{{b.numSize}}\" fill=\"{{b.ink}}\">{{b.num}}</text><ellipse cx=\"42\" cy=\"38\" rx=\"15\" ry=\"7\" transform=\"rotate(-35 42 38)\" fill=\"#fff\" opacity=\"0.22\" filter=\"url(#wtSoft)\"></ellipse></svg>";

function svgFor([id, cat, tier, icon], s) {
  const numeric = /^\d+$/.test(icon);
  const values = Object.assign({}, s.shared, numeric ? s.small : s.big, s.TIER[tier], {
    color: COLORS[cat], size: SIZE, viewBox: VIEWBOX[tier], de: id,
    icon: numeric ? s.small.icon : s.I[icon], num: numeric ? icon : "",
    numSize: numeric ? (icon.length > 3 ? 17 : 21) : 20,
  });
  values.hiT = s.hiFor(values, tier);
  return TEMPLATE.replace(/\{\{b\.(\w+)\}\}/g, (_, key) => String(values[key] ?? ""));
}

// TGA, uncompressed 32-bit BGRA, origin bottom left (as the client and tools/make_media.py write it).
function tga(rgba) {
  const header = Buffer.alloc(18);
  header[2] = 2;
  header.writeUInt16LE(SIZE, 12);
  header.writeUInt16LE(SIZE, 14);
  header[16] = 32;
  header[17] = 8;
  const body = Buffer.alloc(SIZE * SIZE * 4);
  for (let y = 0; y < SIZE; y++) {
    for (let x = 0; x < SIZE; x++) {
      const from = ((SIZE - 1 - y) * SIZE + x) * 4, to = (y * SIZE + x) * 4;
      body[to] = rgba[from + 2]; body[to + 1] = rgba[from + 1]; body[to + 2] = rgba[from]; body[to + 3] = rgba[from + 3];
    }
  }
  return Buffer.concat([header, body]);
}

const I_EXTRA = { tome: "M3 6c3-1.2 6-1 9 1v12c-3-2-6-2.2-9-1z M21 6c-3-1.2-6-1-9 1v12c3-2 6-2.2 9-1z M17 2c-2 2-3.5 5-4 9 M17 2c.5 3-1 6-4 8" };

const browser = await chromium.launch();
const page = await browser.newPage();
const s = shapes();
Object.assign(s.I, I_EXTRA);
mkdirSync(OUT, { recursive: true });
for (const badge of BADGES) {
  const svg = svgFor(badge, s);
  const pixels = await page.evaluate(async ({ svg, size }) => {
    const image = new Image();
    image.src = "data:image/svg+xml;charset=utf-8," + encodeURIComponent(svg);
    await image.decode();
    const canvas = document.createElement("canvas");
    canvas.width = canvas.height = size;
    const context = canvas.getContext("2d");
    context.drawImage(image, 0, 0, size, size);
    return Array.from(context.getImageData(0, 0, size, size).data);
  }, { svg, size: SIZE });
  writeFileSync(join(OUT, badge[0] + ".tga"), tga(Buffer.from(pixels)));
}
await browser.close();
console.log(`${BADGES.length} badges written to ${OUT}`);
