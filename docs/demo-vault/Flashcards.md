# Flashcards

#flashcards/queue

What does a worker hold while it runs a job?::A lease, which ends by itself when the worker dies
How long do we wait between tries?::1, 4 and 16 seconds, then a person is asked
Why can a job run twice?::A lease can end before the worker says that it is done

A job is done when its result is ==saved==, not when it is sent.
