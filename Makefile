IMAGE ?= melko-api:local

test:
	pip install -q -r requirements-dev.txt && pytest -q
build:
	docker build -t $(IMAGE) .
cluster:
	kind create cluster --name melko --config kind-config.yaml
deploy: build
	kind load docker-image $(IMAGE) --name melko
	kubectl apply -f k8s/
	kubectl -n melko rollout status deployment/melko-api
forward:
	kubectl -n melko port-forward svc/melko-api 8080:80
clean:
	kind delete cluster --name melko
