clear; sudo docker stop eurabbit; sudo docker container rm eurabbit; sudo docker buildx build -t eurabbit . && sudo docker run --detach --name=eurabbit -p 8080:161 -v $(pwd)/data:/app/data eurabbit
echo "EuRaBbiT running locally"
echo "Opening the Web Interface"
xdg-open http://localhost:8080 2> /dev/null
echo "Now go find some rabbitholes! 🐇"
