import socket
import sys

from bot import main


def check_single_instance(port: int = 54321):
    """Ensure only one instance of the bot runs by binding a localhost TCP port.

    Returns the bound socket which should be kept open for the program lifetime.
    Exits the process with status 1 if the port is already in use (another instance).
    """
    sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    # Allow immediate reuse on restart; bind error will indicate another active instance.
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        sock.bind(("127.0.0.1", port))
        sock.listen(1)
    except OSError:
        print(f"❌ Another bot instance is already running (port: {port}).")
        print("Please stop the other instance first.")
        sys.exit(1)
    return sock


if __name__ == '__main__':
    sock = check_single_instance()
    try:
        main()
    finally:
        try:
            sock.close()
        except Exception:
            pass
