MATCH (p:Person)-[w:WORKS_ON]->(project:Project)
RETURN project.name AS project,
       count(p) AS people,
       min(w.since) AS started
ORDER BY project;
