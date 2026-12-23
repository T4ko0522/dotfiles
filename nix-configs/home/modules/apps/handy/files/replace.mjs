import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";

const segmenter = new Intl.Segmenter("ja", { granularity: "grapheme" });

// Keep the original graphemes for output, including half-width voiced kana.
function tokens(text) {
  return Array.from(segmenter.segment(text), ({ segment }) => {
    const normalized = segment.normalize("NFKC");
    return {
      original: segment,
      katakana: /^[\p{Script=Katakana}ー]/u.test(normalized),
      kanji: /^\p{Script=Han}/u.test(normalized),
      hiragana: /^[ぁ-ゖ]/u.test(normalized),
      key: normalized.replace(/[ぁ-ゖ]/gu, c =>
        String.fromCodePoint(c.codePointAt(0) + 0x60)
      ),
    };
  });
}

function buildTrie(dictionary) {
  const root = new Map();
  for (const [output, readings] of Object.entries(dictionary)) {
    if (!output || !Array.isArray(readings) || !readings.length)
      throw new Error(`Invalid dictionary entry: ${output}`);
    for (const reading of readings) {
      if (typeof reading !== "string") throw new Error(`Invalid reading for ${output}`);
      const keys = tokens(reading).map(t => t.key).filter(k => k !== " ");
      // A final prolonged sound mark is often omitted in technical terms.
      const optionalEnd = keys.at(-1) === "ー";
      if (optionalEnd) keys.pop();
      if (!keys.length) throw new Error(`Empty reading for ${output}`);
      let node = root;
      for (const key of keys) {
        if (!node.has(key)) node.set(key, new Map());
        node = node.get(key);
      }
      if (node.output && node.output !== output)
        throw new Error(`Conflicting reading: ${reading}`);
      node.output = output;
      node.optionalEnd ||= optionalEnd;
    }
  }
  return root;
}

function insideWord(left, right) {
  if (!left || !right) return false;
  if (right.kanji) return left.kanji;
  if (right.katakana) return left.katakana;
  if (right.hiragana) return left.katakana || left.hiragana;
  return /[a-z0-9]$/i.test(left.key) && /^[a-z0-9]/i.test(right.key);
}

function matchAt(input, start, root, extensionOnly) {
  let node = root;
  let best;
  for (let j = start; j < input.length; j++) {
    const { key } = input[j];
    if (j > start && key === " ") continue;
    node = node.get(key);
    if (!node) break;
    if (!node.output || (extensionOnly && !node.output.startsWith("."))) continue;

    let end = j + 1;
    if (node.optionalEnd && input[end]?.key === "ー") end++;

    // A registered extension can end a word even without a kana boundary.
    if (!extensionOnly && !node.output.startsWith(".")) {
      let dot = end;
      while (input[dot]?.key === " ") dot++;
      const extension = matchAt(input, dot, root, true);
      if (extension && (!best || extension.end > best.end)) {
        best = { output: node.output + extension.output, end: extension.end };
      }
    }

    if (input[end]?.katakana) continue;
    // Keep single-kanji readings such as 炎 out of compounds like 炎上.
    if (input[j].kanji && input[end]?.kanji) continue;
    if (/[a-z0-9]$/i.test(key) && /^[a-z0-9]/i.test(input[end]?.key ?? "")) continue;
    // Prefer an explicit dictionary entry on equally long matches.
    if (!best || end >= best.end) best = { output: node.output, end };
  }
  return best;
}

function replace(text, root) {
  const input = tokens(text);
  let result = "";
  for (let i = 0; i < input.length;) {
    // Allow メモドットエムディー, but never ニックス inside フェニックス.
    const match = matchAt(input, i, root, insideWord(input[i - 1], input[i]));
    result += match?.output ?? input[i].original;
    i = match?.end ?? i + 1;
  }
  return result;
}

// Only explicit self-corrections may appear without a lead-in.
function correctionPattern({ prefixes, corrections, standalone }) {
  const comma = "[ 　]*[、,，][ 　]*";
  function literal(phrase) {
    const words = phrase.split("、").map(word => word.trim());
    if (words.some(word => !word))
      throw new Error(`Empty part in correction phrase: ${phrase}`);
    return words.map(RegExp.escape).join(comma);
  }

  const phrases = standalone.map(literal);
  if (prefixes.length && (corrections.length || standalone.length)) {
    const lead = prefixes.map(literal).join("|");
    const body = [...corrections, ...standalone].map(literal).join("|");
    phrases.unshift(`(?:${lead})${comma}(?:${body})`);
  }
  if (!phrases.length) return null;
  return new RegExp(`(?<![ 　])${comma}(?:${phrases.join("|")})${comma}`, "gu");
}

function correctLine(line, pattern) {
  const matches = [...line.matchAll(pattern)];
  if (!matches.length || line.includes("\t")) return line;

  // Sudachi emits surface, part of speech and normalized form as TSV.
  // Only use offsets that can be verified against the original text.
  const analysis = execFileSync("sudachi", ["--split-sentences", "no"], {
    input: line + "\n", encoding: "utf8",
  });
  const words = [];
  let offset = 0;
  for (const row of analysis.split("\n")) {
    if (!row || row === "EOS") continue;
    const [surface, tags] = row.split("\t");
    if (!tags || !line.startsWith(surface, offset)) return line;
    const [pos] = tags.split(",");
    const start = offset;
    offset += surface.length;
    if (pos !== "空白") words.push({ start, end: offset, pos });
  }
  if (offset !== line.length) return line;

  let result = "";
  let cursor = 0;
  for (const match of matches) {
    const resume = match.index + match[0].length;
    const i = words.findIndex(word => word.end === match.index);
    const after = words.find(word => word.start === resume);
    if (words[i]?.pos !== "名詞" || after?.pos !== "名詞") continue;
    // Leave ambiguous compounds alone rather than deleting a noun fragment.
    const before = words[i - 1];
    if (before && !["助詞", "補助記号"].includes(before.pos)) continue;
    result += line.slice(cursor, words[i].start);
    cursor = resume;
  }
  return result + line.slice(cursor);
}

function removeFillers(line) {
  // Keep ええとこ intact while allowing unpunctuated speech like えっとこれ.
  const filler = /(?<=^|[ 　、,，。.!！?？はがをにでともの])(?:えー?っと(?:ね(?=[、,，]))?|えーと|ええと(?![ぁ-ゖ])|あのー|そのー|うーん|んー)(?![ー」』”"])[ 　]*(?:[、,，][ 　]*)?/gu;
  const cleaned = line.replace(filler, "");
  return cleaned !== line && /^[ 　]*[。.!！?？]?[ 　]*$/u.test(cleaned) ? "" : cleaned;
}

const [dictionaryPath, correctionsPath, text] = process.argv.slice(2);
const dictionary = JSON.parse(readFileSync(dictionaryPath, "utf8"));
const rules = JSON.parse(readFileSync(correctionsPath, "utf8"));
const replaced = replace(text, buildTrie(dictionary));
const pattern = correctionPattern(rules);
// えっと can introduce a self-correction, so consume those phrases first.
process.stdout.write(replaced.replace(/[^\r\n]+/gu, line =>
  removeFillers(pattern ? correctLine(line, pattern) : line)
));
