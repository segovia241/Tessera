'use strict';
const fs = require('fs');
const path = require('path');

const showdown = process.argv[2] || path.join(process.env.HOME, 'Documents/GitHub/pokemon-showdown');
const sim = require(path.join(showdown, 'dist/sim'));
const dir = path.join(__dirname, '../fixtures/scene');

async function collect(stream) {
	const steps = [];
	for (;;) {
		const chunk = await stream.read();
		if (chunk === null || chunk === undefined) break;
		if (chunk.startsWith('|request|')) {
			steps.push({request: JSON.parse(chunk.slice(9))});
		} else if (!chunk.startsWith('|error|')) {
			steps.push({events: chunk.split('\n').filter((line) => line.length > 0)});
		}
	}
	return steps;
}

async function build(name) {
	const source = JSON.parse(fs.readFileSync(path.join(dir, name + '.json'), 'utf8'));
	const battle = new sim.BattleStream();
	const streams = sim.getPlayerStreams(battle);
	const reading = {p1: collect(streams.p1), p2: collect(streams.p2)};
	for (const line of source.inputLog) await streams.omniscient.write(line);
	await streams.omniscient.writeEnd();
	const choices = {p1: [], p2: []};
	for (const line of source.inputLog) {
		const match = /^>(p[12]) (.*)$/.exec(line);
		if (match) choices[match[1]].push(match[2]);
	}
	const result = {
		source: name + '.json',
		format: source.format,
		winner: source.winner,
		sides: {p1: await reading.p1, p2: await reading.p2},
		choices,
	};
	fs.writeFileSync(path.join(dir, name + '.scene.json'), JSON.stringify(result, null, '\t') + '\n');
	console.log(name, result.sides.p1.length, result.sides.p2.length);
}

(async () => {
	for (const file of fs.readdirSync(dir).sort()) {
		if (file.endsWith('.json') && !file.endsWith('.scene.json')) await build(file.slice(0, -5));
	}
	process.exit(0);
})();
