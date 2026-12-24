# Build the fat jar first:  ./mvnw package -DskipTests
FROM azul/zulu-openjdk:27-jre
WORKDIR /app
COPY target/*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
