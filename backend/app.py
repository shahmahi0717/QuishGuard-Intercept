
from flask import Flask
from config import Config


def create_app():

    app = Flask(__name__)

    # Load application configuration
    app.config.from_object(Config)

    @app.route("/")
    def home():
        return "QuishGuard Intercept Backend is Running!"

    return app


if __name__ == "__main__":

    app = create_app()

    app.run(
        debug=app.config["DEBUG"]
    )
