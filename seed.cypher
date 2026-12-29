// A small graph of people and the projects they work on.
CREATE (ada:Person {name: 'Ada', role: 'engineer'})
CREATE (grace:Person {name: 'Grace', role: 'engineer'})
CREATE (noor:Person {name: 'Noor', role: 'maintainer'})
CREATE (relate:Project {name: 'relate', language: 'Rust'})
CREATE (tck:Project {name: 'opencypher-tck', language: 'Gherkin'})
CREATE (ada)-[:WORKS_ON {since: 2024}]->(relate)
CREATE (grace)-[:WORKS_ON {since: 2023}]->(relate)
CREATE (grace)-[:WORKS_ON {since: 2022}]->(tck)
CREATE (noor)-[:WORKS_ON {since: 2021}]->(tck);
